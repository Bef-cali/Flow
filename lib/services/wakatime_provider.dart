import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/wakatime_models.dart';
import 'wakatime_service.dart';
import 'auth_service.dart';

/// State management provider for WakaTime integration
class WakaTimeProvider extends ChangeNotifier {
  final WakaTimeService _wakaTimeService = WakaTimeService();
  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client;

  // Connection state
  bool _isConnected = false;
  bool _isConnecting = false;
  String? _connectionError;
  WakaTimeUser? _wakaTimeUser;
  DateTime? _lastSyncTime;

  // Sync state
  bool _isSyncing = false;
  String? _syncError;
  int _syncProgress = 0;
  SyncStatus _syncStatus = SyncStatus.idle;

  // User data
  List<WakaTimeProject> _projects = [];
  Map<DateTime, WakaTimeDailySummary> _dailySummaries = {};
  Duration _totalTimeThisWeek = Duration.zero;

  // Getters
  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;
  String? get connectionError => _connectionError;
  WakaTimeUser? get wakaTimeUser => _wakaTimeUser;
  DateTime? get lastSyncTime => _lastSyncTime;

  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;
  int get syncProgress => _syncProgress;
  SyncStatus get syncStatus => _syncStatus;

  List<WakaTimeProject> get projects => List.unmodifiable(_projects);
  Map<DateTime, WakaTimeDailySummary> get dailySummaries => Map.unmodifiable(_dailySummaries);
  Duration get totalTimeThisWeek => _totalTimeThisWeek;

  /// Initialize the provider
  Future<void> initialize() async {
    try {
      await _checkConnectionStatus();
      if (_isConnected) {
        await _loadUserProfile();
        await _loadRecentData();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing WakaTime provider: $e');
      }
    }
  }

  /// Connect to WakaTime via OAuth
  Future<bool> connect() async {
    if (_isConnecting) return false;

    try {
      _setConnectingState(true);
      _clearConnectionError();

      // Start OAuth flow
      final tokens = await _wakaTimeService.authorize();
      
      // Get user profile
      final user = await _wakaTimeService.getCurrentUser();
      
      // Store user data in database
      await _storeUserProfile(user);
      
      // Update local state
      _isConnected = true;
      _wakaTimeUser = user;
      
      // Load initial data
      await _loadRecentData();
      
      // Start initial sync
      unawaited(_performInitialSync());
      
      notifyListeners();
      return true;
    } on WakaTimeException catch (e) {
      _setConnectionError('WakaTime connection failed: ${e.message}');
      return false;
    } catch (e) {
      _setConnectionError('Connection failed: ${e.toString()}');
      return false;
    } finally {
      _setConnectingState(false);
    }
  }

  /// Disconnect from WakaTime
  Future<void> disconnect() async {
    try {
      // Remove tokens from WakaTime service
      await _wakaTimeService.disconnect();
      
      // Clear local state
      _isConnected = false;
      _wakaTimeUser = null;
      _projects.clear();
      _dailySummaries.clear();
      _totalTimeThisWeek = Duration.zero;
      _lastSyncTime = null;
      _clearSyncState();
      _clearConnectionError();
      
      notifyListeners();
    } catch (e) {
      _setConnectionError('Failed to disconnect: ${e.toString()}');
    }
  }

  /// Manual sync trigger
  Future<void> sync() async {
    if (!_isConnected || _isSyncing) return;

    try {
      _setSyncState(SyncStatus.syncing, 0);
      
      // Sync last 7 days
      final now = DateTime.now();
      for (int i = 0; i < 7; i++) {
        final date = now.subtract(Duration(days: i));
        await _syncDayData(date);
        
        // Update progress
        final progress = ((i + 1) / 7 * 100).round();
        _setSyncState(SyncStatus.syncing, progress);
      }
      
      // Update projects
      _setSyncState(SyncStatus.syncing, 80);
      await _syncProjects();
      
      // Calculate weekly total
      _setSyncState(SyncStatus.syncing, 90);
      await _calculateWeeklyTotal();
      
      // Mark sync as complete
      _lastSyncTime = DateTime.now();
      await _logSyncSuccess(7);
      
      _setSyncState(SyncStatus.completed, 100);
      
      // Reset to idle after a brief delay
      Timer(const Duration(seconds: 2), () {
        _setSyncState(SyncStatus.idle, 0);
      });
      
    } catch (e) {
      await _logSyncError(e.toString());
      _setSyncState(SyncStatus.failed, 0, e.toString());
      
      // Reset to idle after showing error
      Timer(const Duration(seconds: 5), () {
        _setSyncState(SyncStatus.idle, 0);
      });
    }
  }

  /// Get daily summary for a specific date
  WakaTimeDailySummary? getDailySummary(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _dailySummaries[normalizedDate];
  }

  /// Get total time for a date range
  Duration getTotalTimeForRange(DateTime start, DateTime end) {
    Duration total = Duration.zero;
    
    for (var date = start; date.isBefore(end) || date.isAtSameMomentAs(end); date = date.add(const Duration(days: 1))) {
      final summary = getDailySummary(date);
      if (summary != null) {
        total += summary.grandTotal;
      }
    }
    
    return total;
  }

  /// Check current connection status
  Future<void> _checkConnectionStatus() async {
    try {
      _isConnected = await _wakaTimeService.isAuthorized();
      
      if (_isConnected) {
        // Get last sync time from database
        final user = _authService.currentUser;
        if (user != null) {
          final syncLog = await _supabase
              .from('wakatimesynclog')
              .select('sync_date, created_at')
              .eq('user_id', user.id)
              .order('sync_date', ascending: false)
              .limit(1)
              .maybeSingle();

          if (syncLog != null) {
            _lastSyncTime = DateTime.parse(syncLog['created_at']);
          }
        }
      }
    } catch (e) {
      _isConnected = false;
      if (kDebugMode) {
        print('Error checking connection status: $e');
      }
    }
  }

  /// Load user profile data
  Future<void> _loadUserProfile() async {
    try {
      if (!_isConnected) return;
      
      _wakaTimeUser = await _wakaTimeService.getCurrentUser();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading user profile: $e');
      }
    }
  }

  /// Load recent data from local database
  Future<void> _loadRecentData() async {
    try {
      // Load from database instead of API for better performance
      final user = _authService.currentUser;
      if (user == null) return;

      // Load last 7 days of summaries
      final summariesData = await _supabase
          .from('wakatimeidailysummaries')
          .select()
          .eq('user_id', user.id)
          .gte('date', DateTime.now().subtract(const Duration(days: 7)).toIso8601String().split('T')[0])
          .order('date', ascending: false);

      for (final row in summariesData) {
        final date = DateTime.parse(row['date']);
        final summary = _createSummaryFromDbRow(row);
        _dailySummaries[date] = summary;
      }

      // Load projects
      final projectsData = await _supabase
          .from('wakatimeprojects')
          .select()
          .eq('user_id', user.id)
          .order('total_seconds', ascending: false);

      _projects = projectsData.map((row) => _createProjectFromDbRow(row)).toList();

      await _calculateWeeklyTotal();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading recent data: $e');
      }
    }
  }

  /// Store user profile in database
  Future<void> _storeUserProfile(WakaTimeUser user) async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) return;

      // Update Users table
      await _supabase.from('users').update({
        'wakatime_id': user.id,
        'wakatime_username': user.username,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', currentUser.id);

      // Upsert WakaTime profile
      await _supabase.from('wakatimeuserprofiles').upsert({
        'user_id': currentUser.id,
        'wakatime_user_id': user.id,
        'username': user.username,
        'display_name': user.displayName,
        'avatar_url': user.avatarUrl,
        'timezone': user.timezone,
        'last_heartbeat_at': user.lastHeartbeatAt?.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error storing user profile: $e');
      }
    }
  }

  /// Perform initial sync after connection
  Future<void> _performInitialSync() async {
    // Sync last 7 days of data
    await sync();
  }

  /// Sync data for a specific day
  Future<void> _syncDayData(DateTime date) async {
    try {
      final summary = await _wakaTimeService.getDailySummaries(date);
      
      // Store in database
      await _storeDailySummary(summary);
      
      // Store in local cache
      final normalizedDate = DateTime(date.year, date.month, date.day);
      _dailySummaries[normalizedDate] = summary;
      
    } catch (e) {
      if (kDebugMode) {
        print('Error syncing day data for $date: $e');
      }
      rethrow;
    }
  }

  /// Sync projects data
  Future<void> _syncProjects() async {
    try {
      final projects = await _wakaTimeService.getUserProjects();
      
      // Store in database
      for (final project in projects) {
        await _storeProject(project);
      }
      
      // Update local cache
      _projects = projects;
    } catch (e) {
      if (kDebugMode) {
        print('Error syncing projects: $e');
      }
      rethrow;
    }
  }

  /// Calculate weekly total time
  Future<void> _calculateWeeklyTotal() async {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    
    _totalTimeThisWeek = getTotalTimeForRange(weekStart, now);
  }

  /// Store daily summary in database
  Future<void> _storeDailySummary(WakaTimeDailySummary summary) async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      // Use the same RPC function as the sync service to prevent duplicates
      await _supabase.rpc('sync_wakatime_day_data', params: {
        'p_user_id': user.id,
        'p_date': summary.date.toIso8601String().split('T')[0],
        'p_minutes_coded': summary.totalMinutes,
        'p_grand_total_seconds': summary.grandTotal.inSeconds,
        'p_languages': summary.languages.map((l) => l.toJson()).toList(),
        'p_editors': summary.editors.map((e) => e.toJson()).toList(),
        'p_projects': summary.projects.map((p) => p.toJson()).toList(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error storing daily summary: $e');
      }
    }
  }

  /// Store project in database
  Future<void> _storeProject(WakaTimeProject project) async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      await _supabase.from('wakatimeprojects').upsert({
        'user_id': user.id,
        'wakatime_project_id': project.id,
        'name': project.name,
        'repository': project.repository,
        'last_heartbeat_at': project.lastHeartbeatAt?.toIso8601String(),
        'total_seconds': project.totalTime.inSeconds,
        'badge_id': project.badgeId,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error storing project: $e');
      }
    }
  }

  /// Log successful sync
  Future<void> _logSyncSuccess(int recordsSynced) async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      await _supabase.from('wakatimesynclog').insert({
        'user_id': user.id,
        'sync_date': DateTime.now().toIso8601String().split('T')[0],
        'sync_status': 'success',
        'records_synced': recordsSynced,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error logging sync success: $e');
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
        'error_message': error,
        'records_synced': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error logging sync error: $e');
      }
    }
  }

  /// Helper methods for state management
  void _setConnectingState(bool connecting) {
    _isConnecting = connecting;
    notifyListeners();
  }

  void _setConnectionError(String? error) {
    _connectionError = error;
    notifyListeners();
  }

  void _clearConnectionError() {
    _connectionError = null;
  }

  void _setSyncState(SyncStatus status, int progress, [String? error]) {
    _syncStatus = status;
    _syncProgress = progress;
    _isSyncing = status == SyncStatus.syncing;
    _syncError = error;
    notifyListeners();
  }

  void _clearSyncState() {
    _syncStatus = SyncStatus.idle;
    _syncProgress = 0;
    _isSyncing = false;
    _syncError = null;
  }

  /// Create summary from database row
  WakaTimeDailySummary _createSummaryFromDbRow(Map<String, dynamic> row) {
    return WakaTimeDailySummary(
      date: DateTime.parse(row['date']),
      grandTotal: Duration(seconds: row['grand_total_seconds'] ?? 0),
      languages: (row['languages'] as List?)?.map((l) => WakaTimeLanguage.fromJson(l)).toList() ?? [],
      projects: (row['projects'] as List?)?.map((p) => WakaTimeProject.fromJson(p)).toList() ?? [],
      editors: (row['editors'] as List?)?.map((e) => WakaTimeEditor.fromJson(e)).toList() ?? [],
    );
  }

  /// Create project from database row
  WakaTimeProject _createProjectFromDbRow(Map<String, dynamic> row) {
    return WakaTimeProject(
      id: row['wakatime_project_id'],
      name: row['name'],
      repository: row['repository'],
      lastHeartbeatAt: row['last_heartbeat_at'] != null 
          ? DateTime.parse(row['last_heartbeat_at'])
          : null,
      totalTime: Duration(seconds: row['total_seconds'] ?? 0),
      badgeId: row['badge_id'] ?? 0,
    );
  }

  @override
  void dispose() {
    // Clean up any subscriptions or timers here
    super.dispose();
  }
}

/// Sync status enum
enum SyncStatus {
  idle,
  syncing,
  completed,
  failed,
}