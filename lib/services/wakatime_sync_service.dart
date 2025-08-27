import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/wakatime_models.dart';
import 'wakatime_service.dart';
import 'auth_service.dart';
import 'streak_provider.dart';

/// Background service for synchronizing WakaTime data
class WakaTimeSyncService {
  static final WakaTimeSyncService _instance = WakaTimeSyncService._internal();
  factory WakaTimeSyncService() => _instance;
  WakaTimeSyncService._internal();

  final WakaTimeService _wakaTimeService = WakaTimeService();
  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client;
  StreakProvider? _streakProvider;

  // Sync configuration
  static const Duration syncInterval = Duration(hours: 6); // Every 6 hours
  static const int maxRetries = 3;
  static const int maxDaysToSync = 30; // Maximum days to sync in one batch
  static const Duration rateLimitDelay = Duration(seconds: 2); // Delay between requests
  
  // Sync mutex to prevent concurrent sync operations
  static bool _syncInProgress = false;
  
  Timer? _syncTimer;
  bool _isSyncing = false;
  DateTime? _lastSyncTime;

  /// Set the streak provider for notifications when syncs complete
  void setStreakProvider(StreakProvider streakProvider) {
    _streakProvider = streakProvider;
  }

  /// Initialize the sync service
  Future<void> initialize() async {
    if (kDebugMode) {
      print('Initializing WakaTime sync service');
    }

    // Start periodic sync timer
    _startPeriodicSync();
    
    // Perform initial sync if user is connected
    if (await _wakaTimeService.isAuthorized()) {
      unawaited(_performBackgroundSync());
    }
  }

  /// Start periodic background sync
  void _startPeriodicSync() {
    _syncTimer?.cancel();
    
    _syncTimer = Timer.periodic(syncInterval, (timer) async {
      if (await _wakaTimeService.isAuthorized()) {
        unawaited(_performBackgroundSync());
      }
    });
  }

  /// Perform background sync (non-blocking)
  Future<void> _performBackgroundSync() async {
    if (_isSyncing) return;

    try {
      _isSyncing = true;
      await _syncUserData();
      _lastSyncTime = DateTime.now();
      
      if (kDebugMode) {
        print('Background WakaTime sync completed successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Background WakaTime sync failed: $e');
      }
      // Log error but don't throw - this is background sync
      await _logSyncError('Background sync failed: $e');
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync data for current user
  Future<SyncResult> syncUser({
    DateTime? startDate,
    int? maxDays,
    bool forceSync = false,
  }) async {
    if (_isSyncing && !forceSync) {
      return SyncResult.alreadyRunning();
    }

    final user = _authService.currentUser;
    if (user == null) {
      return SyncResult.error('No authenticated user');
    }

    if (!await _wakaTimeService.isAuthorized()) {
      return SyncResult.error('WakaTime not connected');
    }

    try {
      _isSyncing = true;
      
      final result = await _syncUserDataWithDetails(
        userId: user.id,
        startDate: startDate,
        maxDays: maxDays ?? 7,
      );
      
      _lastSyncTime = DateTime.now();
      return result;
    } catch (e) {
      await _logSyncError(e.toString());
      return SyncResult.error(e.toString());
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync all users with WakaTime connections (for admin/background jobs)
  Future<List<SyncResult>> syncAllUsers() async {
    try {
      // Get all users with WakaTime connections
      final users = await _getUsersWithWakaTime();
      final results = <SyncResult>[];

      for (final user in users) {
        try {
          final result = await _syncSpecificUser(user);
          results.add(result);
          
          // Respect rate limits
          await Future.delayed(rateLimitDelay);
        } catch (e) {
          if (kDebugMode) {
            print('Failed to sync user ${user['id']}: $e');
          }
          results.add(SyncResult.error('User ${user['id']}: $e'));
        }
      }

      return results;
    } catch (e) {
      throw Exception('Failed to sync all users: $e');
    }
  }

  /// Sync data for the current user (internal)
  Future<void> _syncUserData() async {
    final user = _authService.currentUser;
    if (user == null) return;

    await _syncUserDataWithDetails(userId: user.id);
  }

  /// Sync user data with detailed tracking
  Future<SyncResult> _syncUserDataWithDetails({
    required String userId,
    DateTime? startDate,
    int maxDays = 7,
  }) async {
    // Prevent concurrent sync operations for the same user
    if (_syncInProgress) {
      return SyncResult.error('Sync already in progress for this user');
    }

    _syncInProgress = true;
    
    final syncStartTime = DateTime.now();
    int recordsSynced = 0;
    final errors = <String>[];

    try {
      // Determine date range to sync
      final endDate = DateTime.now();
      final actualStartDate = startDate ?? 
          await _getLastSyncDate(userId) ?? 
          endDate.subtract(Duration(days: maxDays));

      // Limit the number of days to prevent overwhelming the API
      final daysDifference = endDate.difference(actualStartDate).inDays;
      final daysToSync = min(daysDifference, maxDaysToSync);
      
      if (kDebugMode) {
        print('Syncing $daysToSync days of WakaTime data for user $userId');
      }

      // Sync daily summaries
      for (int i = 0; i <= daysToSync; i++) {
        final date = actualStartDate.add(Duration(days: i));
        
        try {
          await _syncDayData(userId, date);
          recordsSynced++;
          
          // Respect API rate limits
          await Future.delayed(rateLimitDelay);
        } catch (e) {
          errors.add('Day ${date.toIso8601String().split('T')[0]}: $e');
          if (kDebugMode) {
            print('Failed to sync day $date: $e');
          }
        }
      }

      // Sync user profile
      try {
        await _syncUserProfile(userId);
      } catch (e) {
        errors.add('Profile sync: $e');
        if (kDebugMode) {
          print('Failed to sync user profile: $e');
        }
      }

      // Sync projects
      try {
        await _syncUserProjects(userId);
      } catch (e) {
        errors.add('Projects sync: $e');
        if (kDebugMode) {
          print('Failed to sync user projects: $e');
        }
      }

      // Log successful sync
      final syncDuration = DateTime.now().difference(syncStartTime);
      await _logSyncSuccess(
        userId: userId,
        recordsSynced: recordsSynced,
        syncDuration: syncDuration,
      );

      // Notify streak provider if sync was successful and we have records
      if (recordsSynced > 0 && _streakProvider != null) {
        if (kDebugMode) {
          print('WakaTimeSyncService: Notifying streak provider of successful sync ($recordsSynced records)');
        }
        
        // Don't await this to avoid blocking the sync completion
        _streakProvider!.calculateStreak().catchError((e) {
          if (kDebugMode) {
            print('WakaTimeSyncService: Error updating streak after sync: $e');
          }
        });
      }

      if (errors.isEmpty) {
        return SyncResult.success(recordsSynced);
      } else {
        return SyncResult.partial(recordsSynced, errors);
      }
    } catch (e) {
      await _logSyncError('Full sync failed for user $userId: $e');
      return SyncResult.error(e.toString());
    } finally {
      _syncInProgress = false;
    }
  }

  /// Sync data for a specific day
  Future<void> _syncDayData(String userId, DateTime date) async {
    try {
      // Get WakaTime data for the day
      final summary = await _wakaTimeService.getDailySummaries(date);
      
      // Use a transaction to prevent duplicates and ensure consistency
      await _supabase.rpc('sync_wakatime_day_data', params: {
        'p_user_id': userId,
        'p_date': date.toIso8601String().split('T')[0],
        'p_minutes_coded': summary.totalMinutes,
        'p_grand_total_seconds': summary.grandTotal.inSeconds,
        'p_languages': summary.languages.map((l) => l.toJson()).toList(),
        'p_editors': summary.editors.map((e) => e.toJson()).toList(),
        'p_projects': summary.projects.map((p) => p.toJson()).toList(),
      });

    } catch (e) {
      throw Exception('Failed to sync day data for $date: $e');
    }
  }

  /// Sync user profile data
  Future<void> _syncUserProfile(String userId) async {
    try {
      final wakaTimeUser = await _wakaTimeService.getCurrentUser();
      
      // Update Users table
      await _supabase.from('users').update({
        'wakatime_id': wakaTimeUser.id,
        'wakatime_username': wakaTimeUser.username,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      // Store detailed profile (if table exists)
      try {
        await _supabase.from('wakatimeuserprofiles').upsert({
          'user_id': userId,
          'wakatime_user_id': wakaTimeUser.id,
          'username': wakaTimeUser.username,
          'display_name': wakaTimeUser.displayName,
          'avatar_url': wakaTimeUser.avatarUrl,
          'timezone': wakaTimeUser.timezone,
          'last_heartbeat_at': wakaTimeUser.lastHeartbeatAt?.toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        // Table might not exist - that's okay
        if (kDebugMode) {
          print('Profile detail sync skipped: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to sync user profile: $e');
    }
  }

  /// Sync user projects
  Future<void> _syncUserProjects(String userId) async {
    try {
      final projects = await _wakaTimeService.getUserProjects();
      
      // Store projects (if table exists)
      for (final project in projects) {
        try {
          await _supabase.from('wakatimeprojects').upsert({
            'user_id': userId,
            'wakatime_project_id': project.id,
            'name': project.name,
            'repository': project.repository,
            'last_heartbeat_at': project.lastHeartbeatAt?.toIso8601String(),
            'total_seconds': project.totalTime.inSeconds,
            'badge_id': project.badgeId,
            'updated_at': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          // Table might not exist or individual project sync failed
          if (kDebugMode) {
            print('Project ${project.name} sync skipped: $e');
          }
        }
      }
    } catch (e) {
      throw Exception('Failed to sync user projects: $e');
    }
  }

  /// Sync specific user (for batch operations)
  Future<SyncResult> _syncSpecificUser(Map<String, dynamic> userRow) async {
    final userId = userRow['id'] as String;
    
    try {
      // This would require implementing token management for each user
      // For now, we'll skip this as it requires more complex token handling
      return SyncResult.error('Batch user sync not implemented');
    } catch (e) {
      return SyncResult.error(e.toString());
    }
  }

  /// Get users with WakaTime connections
  Future<List<Map<String, dynamic>>> _getUsersWithWakaTime() async {
    try {
      final result = await _supabase
          .from('users')
          .select('id, wakatime_id, wakatime_username')
          .not('wakatime_id', 'is', null);
      
      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      throw Exception('Failed to get WakaTime users: $e');
    }
  }

  /// Get the last successful sync date for a user
  Future<DateTime?> _getLastSyncDate(String userId) async {
    try {
      final result = await _supabase
          .from('wakatimesynclog')
          .select('sync_date')
          .eq('user_id', userId)
          .eq('sync_status', 'success')
          .order('sync_date', ascending: false)
          .limit(1)
          .maybeSingle();

      if (result != null) {
        return DateTime.parse(result['sync_date']);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Failed to get last sync date: $e');
      }
      return null;
    }
  }

  /// Log successful sync
  Future<void> _logSyncSuccess({
    required String userId,
    required int recordsSynced,
    required Duration syncDuration,
  }) async {
    try {
      await _supabase.from('wakatimesynclog').insert({
        'user_id': userId,
        'sync_date': DateTime.now().toIso8601String().split('T')[0],
        'sync_status': 'success',
        'records_synced': recordsSynced,
        'sync_duration_ms': syncDuration.inMilliseconds,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Failed to log sync success: $e');
      }
    }
  }

  /// Log sync error
  Future<void> _logSyncError(String error) async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      await _supabase.from('wakatimesynclog').insert({
        'user_id': user.id,
        'sync_date': DateTime.now().toIso8601String().split('T')[0],
        'sync_status': 'failed',
        'error_message': error.length > 500 ? error.substring(0, 500) : error,
        'records_synced': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Failed to log sync error: $e');
      }
    }
  }

  /// Force sync now (for manual triggers)
  Future<SyncResult> forceSyncNow() async {
    return await syncUser(forceSync: true, maxDays: 7);
  }

  /// Check if sync is currently running
  bool get isSyncing => _isSyncing;

  /// Get last sync time
  DateTime? get lastSyncTime => _lastSyncTime;

  /// Clean up old sync logs (call periodically)
  Future<int> cleanupOldSyncLogs({int keepDays = 30}) async {
    try {
      final cutoffDate = DateTime.now()
          .subtract(Duration(days: keepDays))
          .toIso8601String()
          .split('T')[0];

      final result = await _supabase
          .from('wakatimesynclog')
          .delete()
          .lt('sync_date', cutoffDate);

      return result.length;
    } catch (e) {
      if (kDebugMode) {
        print('Failed to cleanup old sync logs: $e');
      }
      return 0;
    }
  }

  /// Stop the sync service
  void dispose() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _isSyncing = false;
  }

  /// Restart sync service (useful after settings changes)
  void restart() {
    dispose();
    _startPeriodicSync();
  }
}

/// Result of a sync operation
class SyncResult {
  final bool success;
  final int recordsSynced;
  final List<String> errors;
  final String? errorMessage;

  SyncResult._({
    required this.success,
    required this.recordsSynced,
    required this.errors,
    this.errorMessage,
  });

  factory SyncResult.success(int recordsSynced) {
    return SyncResult._(
      success: true,
      recordsSynced: recordsSynced,
      errors: [],
    );
  }

  factory SyncResult.partial(int recordsSynced, List<String> errors) {
    return SyncResult._(
      success: false,
      recordsSynced: recordsSynced,
      errors: errors,
    );
  }

  factory SyncResult.error(String message) {
    return SyncResult._(
      success: false,
      recordsSynced: 0,
      errors: [],
      errorMessage: message,
    );
  }

  factory SyncResult.alreadyRunning() {
    return SyncResult._(
      success: false,
      recordsSynced: 0,
      errors: [],
      errorMessage: 'Sync is already running',
    );
  }

  bool get isPartialSuccess => !success && recordsSynced > 0;
  bool get hasErrors => errors.isNotEmpty || errorMessage != null;
  
  String get message {
    if (success) {
      return 'Successfully synced $recordsSynced records';
    } else if (isPartialSuccess) {
      return 'Partially synced $recordsSynced records with ${errors.length} errors';
    } else if (errorMessage != null) {
      return errorMessage!;
    } else {
      return 'Sync failed with ${errors.length} errors';
    }
  }
}

/// Helper function to fire and forget async operations
void unawaited(Future<void> future) {
  future.catchError((error) {
    if (kDebugMode) {
      print('Unawaited operation failed: $error');
    }
  });
}