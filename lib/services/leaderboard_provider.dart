import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/leaderboard_models.dart';
import 'leaderboard_service.dart';
import 'auth_service.dart';

/// State management provider for leaderboard functionality
class LeaderboardProvider extends ChangeNotifier {
  final LeaderboardService _leaderboardService = LeaderboardService();
  final AuthService _authService = AuthService();

  // State variables
  List<LeaderboardEntry> _entries = [];
  UserRankInfo? _userRank;
  LeaderboardStats? _stats;
  LeaderboardFilter _filter = LeaderboardFilter();
  
  bool _isLoading = false;
  String? _error;
  DateTime? _lastUpdated;

  // Auto-refresh timer
  Timer? _refreshTimer;
  static const Duration _refreshInterval = Duration(minutes: 5);

  // Getters
  List<LeaderboardEntry> get entries => List.unmodifiable(_entries);
  UserRankInfo? get userRank => _userRank;
  LeaderboardStats? get stats => _stats;
  LeaderboardFilter get filter => _filter;
  
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get lastUpdated => _lastUpdated;
  
  bool get hasData => _entries.isNotEmpty;
  int get totalParticipants => _entries.length;

  /// Initialize the provider
  Future<void> initialize() async {
    try {
      await refreshLeaderboard();
      _startAutoRefresh();
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing leaderboard provider: $e');
      }
    }
  }

  /// Refresh leaderboard data
  Future<void> refreshLeaderboard() async {
    if (_isLoading) return;

    try {
      _setLoading(true);
      _clearError();

      // Fetch leaderboard entries
      final entries = await _leaderboardService.getWeeklyLeaderboard(
        weekStart: _filter.weekStart,
        mode: _filter.mode,
        limit: _filter.limit,
      );

      // Fetch user rank
      final userRank = await _leaderboardService.getUserRank(
        weekStart: _filter.weekStart,
        mode: _filter.mode,
      );

      // Fetch stats
      final stats = await _leaderboardService.getLeaderboardStats(
        weekStart: _filter.weekStart,
        mode: _filter.mode,
      );

      // Update state
      _entries = entries;
      _userRank = userRank;
      _stats = stats;
      _lastUpdated = DateTime.now();

      if (kDebugMode) {
        print('Leaderboard refreshed: ${entries.length} entries, mode: ${_filter.mode}');
        print('DEBUG: Refreshed entries details:');
        for (int i = 0; i < entries.length && i < 5; i++) {
          final entry = entries[i];
          print('  ${i + 1}. ${entry.displayName} - ${entry.totalMinutes}min (rank: ${entry.rank})');
        }
        print('DEBUG: Top performers after refresh: ${topPerformers.length}');
        
        // If we have fewer entries than expected, run debug analysis
        if (entries.length < 2) {
          print('DEBUG: Running detailed analysis due to low entry count...');
          _runDebugAnalysis();
        }
      }

      notifyListeners();
    } catch (e) {
      _setError('Failed to load leaderboard: ${e.toString()}');
      if (kDebugMode) {
        print('Error refreshing leaderboard: $e');
      }
    } finally {
      _setLoading(false);
    }
  }

  /// Update filter and refresh data
  Future<void> updateFilter(LeaderboardFilter newFilter) async {
    if (_filter.mode == newFilter.mode && 
        _filter.weekStart == newFilter.weekStart &&
        _filter.limit == newFilter.limit) {
      return; // No change needed
    }

    _filter = newFilter;
    await refreshLeaderboard();
  }

  /// Switch leaderboard mode
  Future<void> switchMode(LeaderboardMode mode) async {
    if (_filter.mode == mode) return;
    
    await updateFilter(_filter.copyWith(mode: mode));
  }

  /// Navigate to different week
  Future<void> navigateToWeek(DateTime weekStart) async {
    await updateFilter(_filter.copyWith(weekStart: weekStart));
  }

  /// Navigate to current week
  Future<void> goToCurrentWeek() async {
    final currentWeekStart = _getCurrentWeekStart();
    if (_filter.weekStart.isAtSameMomentAs(currentWeekStart)) return;
    
    await navigateToWeek(currentWeekStart);
  }

  /// Navigate to previous week
  Future<void> goToPreviousWeek() async {
    final previousWeek = _filter.weekStart.subtract(const Duration(days: 7));
    await navigateToWeek(previousWeek);
  }

  /// Navigate to next week
  Future<void> goToNextWeek() async {
    final nextWeek = _filter.weekStart.add(const Duration(days: 7));
    await navigateToWeek(nextWeek);
  }

  /// Get user's current entry from leaderboard
  LeaderboardEntry? getUserEntry() {
    final userId = _authService.currentUser?.id;
    if (userId == null) return null;

    return _entries.cast<LeaderboardEntry?>().firstWhere(
      (entry) => entry?.userId == userId,
      orElse: () => null,
    );
  }

  /// Check if user is in top N
  bool isUserInTopN(int n) {
    final userEntry = getUserEntry();
    return userEntry != null && userEntry.rank <= n;
  }

  /// Get entries around user's rank (for "around me" view)
  List<LeaderboardEntry> getEntriesAroundUser({int radius = 2}) {
    final userEntry = getUserEntry();
    if (userEntry == null) return [];

    final startIndex = (userEntry.rank - radius - 1).clamp(0, _entries.length);
    final endIndex = (userEntry.rank + radius).clamp(0, _entries.length);

    return _entries.sublist(startIndex, endIndex);
  }

  /// Get week range string for display
  String get weekRangeString {
    return _leaderboardService.getWeekRangeString(_filter.weekStart);
  }

  /// Check if viewing current week
  bool get isCurrentWeek {
    return _leaderboardService.isCurrentWeek(_filter.weekStart);
  }

  /// Check if can navigate to next week (prevent going beyond current week)
  bool get canGoToNextWeek {
    final nextWeek = _filter.weekStart.add(const Duration(days: 7));
    final currentWeekStart = _getCurrentWeekStart();
    return nextWeek.isBefore(currentWeekStart) || nextWeek.isAtSameMomentAs(currentWeekStart);
  }

  /// Start auto-refresh timer
  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    
    if (!isCurrentWeek) return; // Only auto-refresh current week
    
    _refreshTimer = Timer.periodic(_refreshInterval, (timer) {
      if (!_isLoading) {
        refreshLeaderboard();
      }
    });
  }

  /// Stop auto-refresh timer
  void _stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// Get current week start
  DateTime _getCurrentWeekStart() {
    final now = DateTime.now();
    final weekday = now.weekday;
    return now.subtract(Duration(days: weekday - 1)).copyWith(
      hour: 0,
      minute: 0,
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
  }

  /// Get top performers (podium positions)
  List<LeaderboardEntry> get topPerformers {
    if (kDebugMode) {
      print('DEBUG: Total entries in provider: ${_entries.length}');
      print('DEBUG: All entries: ${_entries.map((e) => '${e.rank}: ${e.displayName} (${e.totalMinutes}min)').join(', ')}');
      final top3 = _entries.take(3).toList();
      print('DEBUG: Top 3 performers: ${top3.map((e) => '${e.rank}: ${e.displayName}').join(', ')}');
    }
    return _entries.take(3).toList();
  }

  /// Get remaining entries (after top 3)
  List<LeaderboardEntry> get remainingEntries {
    return _entries.skip(3).toList();
  }

  /// Check if leaderboard is empty
  bool get isEmpty => _entries.isEmpty && !_isLoading;

  /// Get user's improvement from last week (placeholder - would need historical data)
  Future<int?> getUserImprovement() async {
    // This would require comparing current week with previous week
    // Implementation depends on whether you want to store historical data
    return null; // Placeholder
  }

  /// Force refresh (for pull-to-refresh)
  Future<void> forceRefresh() async {
    _lastUpdated = null; // Reset last updated to force fresh data
    await refreshLeaderboard();
  }

  /// Helper methods for state management
  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  /// Debug analysis method to understand data issues
  Future<void> _runDebugAnalysis() async {
    try {
      final debugInfo = await _leaderboardService.debugLeaderboardData(
        weekStart: _filter.weekStart,
        mode: _filter.mode,
      );
      
      print('DEBUG ANALYSIS RESULTS:');
      print('  Week: ${debugInfo['week_start']} to ${debugInfo['week_end']}');
      print('  Mode: ${debugInfo['mode']}');
      print('  Unique users found: ${debugInfo['unique_users']}');
      print('  Raw records: ${debugInfo['raw_records_count']}');
      print('  RPC debug success: ${debugInfo['rpc_debug_success']}');
      
      if (debugInfo['rpc_debug_success'] == false) {
        print('  RPC error: ${debugInfo['rpc_debug_error']}');
      }
      
      final userBreakdown = debugInfo['user_breakdown'] as List?;
      if (userBreakdown != null) {
        print('  User breakdown:');
        for (final user in userBreakdown) {
          print('    ${user['name']}: ${user['total_minutes']}min, sources: ${user['sources']}, wakatime: ${user['has_wakatime']}');
        }
      }
    } catch (e) {
      print('DEBUG: Analysis failed: $e');
    }
  }

  @override
  void dispose() {
    _stopAutoRefresh();
    super.dispose();
  }
}