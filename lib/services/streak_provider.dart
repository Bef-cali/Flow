import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/streak_models.dart';
import 'streak_service.dart';
import 'auth_service.dart';

/// State management provider for streak data and operations
/// Handles real-time streak tracking and UI state updates
class StreakProvider extends ChangeNotifier {
  final StreakService _streakService = StreakService();
  final AuthService _authService = AuthService();

  StreakInfo? _currentStreak;
  List<DailyActivity> _streakHistory = [];
  bool _isLoading = false;
  String? _error;
  DateTime? _lastCalculation;

  // Cache timer to prevent too frequent calculations
  Timer? _calculationDebounceTimer;
  static const Duration _calculationDebounce = Duration(seconds: 5);

  /// Current user's streak information
  StreakInfo? get currentStreak => _currentStreak;

  /// User's streak history for display
  List<DailyActivity> get streakHistory => List.unmodifiable(_streakHistory);

  /// Loading state
  bool get isLoading => _isLoading;

  /// Error message if any
  String? get error => _error;

  /// Whether streak data has been loaded
  bool get hasData => _currentStreak != null;

  /// Current streak days (0 if no streak)
  int get currentStreakDays => _currentStreak?.currentStreak ?? 0;

  /// Longest streak days
  int get longestStreakDays => _currentStreak?.longestStreak ?? 0;

  /// Whether user was active today
  bool get isActiveToday => _currentStreak?.isActiveToday ?? false;

  /// Streak status text for display
  String get streakStatus => _currentStreak?.streakStatus ?? 'No active streak';

  /// Streak emoji for display
  String get streakEmoji => _currentStreak?.streakEmoji ?? '💤';

  /// Initialize provider and load initial data
  Future<void> initialize() async {
    if (_authService.currentUser == null) {
      if (kDebugMode) {
        print('StreakProvider: No authenticated user, skipping initialization');
      }
      return;
    }

    if (kDebugMode) {
      print('StreakProvider: Initializing...');
    }

    await refreshStreak();
  }

  /// Refresh streak data from database
  Future<void> refreshStreak() async {
    try {
      _setLoading(true);
      _clearError();

      if (_authService.currentUser == null) {
        _setError('No authenticated user');
        return;
      }

      if (kDebugMode) {
        print('StreakProvider: Refreshing streak data...');
      }

      // Get current streak and history concurrently
      final results = await Future.wait([
        _streakService.getUserStreak(),
        _streakService.getStreakHistory(days: 30),
      ]);

      _currentStreak = results[0] as StreakInfo?;
      _streakHistory = results[1] as List<DailyActivity>;
      _lastCalculation = DateTime.now();

      if (kDebugMode) {
        print('StreakProvider: Refreshed - Current: ${_currentStreak?.currentStreak ?? 0} days, History: ${_streakHistory.length} days');
      }

    } catch (e) {
      _setError('Failed to refresh streak: $e');
      if (kDebugMode) {
        print('StreakProvider: Error refreshing streak: $e');
      }
    } finally {
      _setLoading(false);
    }
  }

  /// Calculate and update streak (debounced to prevent excessive calls)
  Future<void> calculateStreak({bool force = false}) async {
    try {
      if (_authService.currentUser == null) {
        if (kDebugMode) {
          print('StreakProvider: No user, skipping calculation');
        }
        return;
      }

      // Debounce calculation unless forced
      if (!force && _calculationDebounceTimer?.isActive == true) {
        if (kDebugMode) {
          print('StreakProvider: Calculation debounced, skipping');
        }
        return;
      }

      // Check if we calculated recently (unless forced)
      if (!force && _lastCalculation != null) {
        final timeSinceLastCalculation = DateTime.now().difference(_lastCalculation!);
        if (timeSinceLastCalculation < _calculationDebounce) {
          if (kDebugMode) {
            print('StreakProvider: Recent calculation, skipping (${timeSinceLastCalculation.inSeconds}s ago)');
          }
          return;
        }
      }
      
      // Early return if we already have recent data and this isn't forced
      // This prevents calculations during active timer sessions
      if (!force && hasData && _lastCalculation != null) {
        final timeSinceUpdate = DateTime.now().difference(_lastCalculation!);
        if (timeSinceUpdate < const Duration(minutes: 1)) {
          if (kDebugMode) {
            print('StreakProvider: Recent data exists, skipping calculation');
          }
          return;
        }
      }

      if (kDebugMode) {
        print('StreakProvider: Calculating streak${force ? ' (forced)' : ''}...');
      }

      _setLoading(true);
      _clearError();

      final result = await _streakService.calculateAndUpdateStreak();
      
      if (result.wasUpdated) {
        _currentStreak = result.streakInfo;
        _lastCalculation = DateTime.now();

        if (kDebugMode) {
          print('StreakProvider: Streak updated - ${result.reason}');
        }

        // Also refresh history if streak was updated
        _streakHistory = await _streakService.getStreakHistory(days: 30);
      } else if (kDebugMode) {
        print('StreakProvider: Streak unchanged - ${result.reason}');
      }

      // Set up debounce timer for next calculation
      _calculationDebounceTimer?.cancel();
      _calculationDebounceTimer = Timer(_calculationDebounce, () {
        // Timer expired, ready for next calculation
      });

    } catch (e) {
      _setError('Failed to calculate streak: $e');
      if (kDebugMode) {
        print('StreakProvider: Error calculating streak: $e');
      }
    } finally {
      _setLoading(false);
    }
  }

  /// Handle activity completion (called by timer or wakatime)
  Future<void> onActivityCompleted({
    DateTime? activityDate,
    int minutes = 0,
  }) async {
    try {
      if (_authService.currentUser == null || minutes <= 0) {
        if (kDebugMode) {
          print('StreakProvider: Skipping activity completion - no user or no minutes');
        }
        return;
      }
      
      // Only process substantial completed sessions (minimum 1 minute)
      if (minutes < 1) {
        if (kDebugMode) {
          print('StreakProvider: Skipping activity completion - session too short ($minutes minutes)');
        }
        return;
      }

      if (kDebugMode) {
        print('StreakProvider: Processing completed activity - $minutes minutes on ${activityDate?.toIso8601String().split('T')[0] ?? 'today'}');
      }

      _setLoading(true);
      _clearError();

      final result = await _streakService.updateStreakForActivity(
        activityDate: activityDate,
        minutes: minutes,
      );

      if (result.wasUpdated) {
        _currentStreak = result.streakInfo;
        _lastCalculation = DateTime.now();

        // Refresh history to show new activity
        _streakHistory = await _streakService.getStreakHistory(days: 30);

        if (kDebugMode) {
          print('StreakProvider: Streak updated after activity - ${result.reason}');
        }
      }

    } catch (e) {
      _setError('Failed to update streak for activity: $e');
      if (kDebugMode) {
        print('StreakProvider: Error updating streak for activity: $e');
      }
    } finally {
      _setLoading(false);
    }
  }

  /// Force recalculate streak (for manual refresh)
  Future<void> recalculateStreak() async {
    if (kDebugMode) {
      print('StreakProvider: Force recalculating streak...');
    }
    await calculateStreak(force: true);
  }

  /// Get activities for a specific date range
  Future<List<DailyActivity>> getActivitiesForPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      if (_authService.currentUser == null) return [];

      final days = endDate.difference(startDate).inDays + 1;
      return await _streakService.getStreakHistory(days: days);
    } catch (e) {
      if (kDebugMode) {
        print('StreakProvider: Error getting activities for period: $e');
      }
      return [];
    }
  }

  /// Check if user has activity on a specific date
  bool hasActivityOnDate(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _streakHistory.any((activity) => 
        activity.normalizedDate == normalizedDate && activity.isActive);
  }

  /// Get activity minutes for a specific date
  int getActivityMinutesForDate(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final activity = _streakHistory.firstWhere(
      (activity) => activity.normalizedDate == normalizedDate,
      orElse: () => DailyActivity(
        date: date,
        totalMinutes: 0,
        sources: [],
      ),
    );
    return activity.totalMinutes;
  }

  /// Clear all data (for logout)
  void clear() {
    _currentStreak = null;
    _streakHistory.clear();
    _error = null;
    _isLoading = false;
    _lastCalculation = null;
    _calculationDebounceTimer?.cancel();
    
    if (kDebugMode) {
      print('StreakProvider: Cleared all data');
    }
    
    notifyListeners();
  }

  /// Set loading state (optimized to prevent excessive notifications)
  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      // Only notify listeners if we're not just briefly setting loading state
      // This prevents rapid loading state changes from causing UI rebuilds
      if (!loading || !hasData) {
        notifyListeners();
      }
    }
  }

  /// Set error message
  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _calculationDebounceTimer?.cancel();
    super.dispose();
  }

  /// Debug method to get provider state
  Map<String, dynamic> getDebugInfo() {
    return {
      'hasData': hasData,
      'isLoading': isLoading,
      'error': error,
      'currentStreak': currentStreakDays,
      'longestStreak': longestStreakDays,
      'isActiveToday': isActiveToday,
      'historyLength': _streakHistory.length,
      'lastCalculation': _lastCalculation?.toIso8601String(),
      'debounceActive': _calculationDebounceTimer?.isActive,
    };
  }
}