import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/leaderboard_models.dart';
import 'auth_service.dart';

/// Service for managing leaderboard data and rankings
class LeaderboardService {
  static final LeaderboardService _instance = LeaderboardService._internal();
  factory LeaderboardService() => _instance;
  LeaderboardService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  final AuthService _authService = AuthService();

  /// Get weekly leaderboard with dual-mode support
  Future<List<LeaderboardEntry>> getWeeklyLeaderboard({
    DateTime? weekStart,
    LeaderboardMode mode = LeaderboardMode.combined,
    int limit = 50,
  }) async {
    try {
      final actualWeekStart = weekStart ?? _getWeekStart();
      final weekEnd = actualWeekStart.add(const Duration(days: 6));

      if (kDebugMode) {
        print('Fetching leaderboard: $mode mode, week: ${actualWeekStart.toIso8601String().split('T')[0]} - ${weekEnd.toIso8601String().split('T')[0]}');
      }

      // Build the query based on mode
      String sourceFilter = '';
      if (mode == LeaderboardMode.wakatimeOnly) {
        sourceFilter = " AND source = 'wakatime'";
      }

      // Use parameterized query with corrected parameter names and types
      final String? sourceFilterValue = mode == LeaderboardMode.wakatimeOnly ? 'wakatime' : null;
      
      if (kDebugMode) {
        print('RPC params: week_start=${actualWeekStart.toIso8601String().split('T')[0]}, week_end=${weekEnd.toIso8601String().split('T')[0]}, source_filter=$sourceFilterValue, limit=$limit');
      }
      
      final result = await _supabase
          .rpc('get_weekly_leaderboard', params: {
            'week_start_date': actualWeekStart.toIso8601String().split('T')[0],
            'week_end_date': weekEnd.toIso8601String().split('T')[0],
            'source_filter': sourceFilterValue,
            'entry_limit': limit,
          });

      final entries = <LeaderboardEntry>[];
      int rank = 1;

      if (kDebugMode) {
        print('RPC result: ${result.length} entries');
        for (final row in result.take(3)) {
          print('  RPC entry: ${row['name']} - ${row['total_minutes']}min');
        }
      }

      for (final row in result) {
        // Ensure proper name handling from database
        String userName = (row['name'] as String?) ?? 'Unknown User';
        if (userName.trim().isEmpty) {
          userName = 'Unknown User';
        }
        
        // Handle wakatime_username - convert empty strings to null for proper fallback
        String? wakatimeUsername = row['wakatime_username'] as String?;
        if (wakatimeUsername != null && wakatimeUsername.trim().isEmpty) {
          wakatimeUsername = null;
        }
        
        final entry = LeaderboardEntry(
          rank: rank,
          userId: row['user_id'],
          userName: userName,
          avatarUrl: row['avatar_url'],
          wakatimeUsername: wakatimeUsername,
          totalMinutes: (row['total_minutes'] as int?) ?? 0,
          activeDays: (row['active_days'] as int?) ?? 0,
          weekStart: actualWeekStart,
        );
        entries.add(entry);
        rank++;
      }

      if (kDebugMode) {
        print('RPC success: ${entries.length} entries created');
        for (final entry in entries.take(3)) {
          print('  Entry: userName="${entry.userName}", wakatimeUsername="${entry.wakatimeUsername}", displayName="${entry.displayName}"');
        }
      }

      return entries;
    } catch (e) {
      if (kDebugMode) {
        print('RPC leaderboard query failed, using fallback: $e');
      }
      // Fallback to Supabase query if RPC fails
      return await _getWeeklyLeaderboardFallback(
        weekStart: weekStart,
        mode: mode,
        limit: limit,
      );
    }
  }

  /// Fallback leaderboard query using standard Supabase methods
  Future<List<LeaderboardEntry>> _getWeeklyLeaderboardFallback({
    DateTime? weekStart,
    LeaderboardMode mode = LeaderboardMode.combined,
    int limit = 50,
  }) async {
    try {
      final actualWeekStart = weekStart ?? _getWeekStart();
      final weekEnd = actualWeekStart.add(const Duration(days: 6));

      if (kDebugMode) {
        print('Fallback query: ${actualWeekStart.toIso8601String().split('T')[0]} to ${weekEnd.toIso8601String().split('T')[0]}, mode: $mode');
      }

      // Build the query - ensure we only get positive minutes
      var query = _supabase
          .from('daily_stats')
          .select('''
            user_id,
            minutes_coded,
            date,
            source,
            users!inner(name, avatar_url, wakatime_username)
          ''')
          .gte('date', actualWeekStart.toIso8601String().split('T')[0])
          .lte('date', weekEnd.toIso8601String().split('T')[0])
          .gt('minutes_coded', 0); // Only include positive minutes

      // Apply mode filter
      if (mode == LeaderboardMode.wakatimeOnly) {
        query = query.eq('source', 'wakatime');
      }

      final result = await query;

      if (kDebugMode) {
        print('Fallback raw results: ${result.length} records');
        for (final row in result.take(5)) {
          final user = row['users'] as Map<String, dynamic>;
          print('  User: ${user['name']}, Minutes: ${row['minutes_coded']}, Source: ${row['source']}');
        }
      }

      // Group by user and sum minutes, count active days
      final Map<String, Map<String, dynamic>> userTotals = {};
      
      for (final row in result) {
        final userId = row['user_id'] as String;
        final minutes = row['minutes_coded'] as int;
        final date = row['date'] as String;
        final user = row['users'] as Map<String, dynamic>;
        
        if (userTotals.containsKey(userId)) {
          userTotals[userId]!['total_minutes'] += minutes;
          userTotals[userId]!['active_dates'].add(date);
        } else {
          userTotals[userId] = {
            'user_id': userId,
            'total_minutes': minutes,
            'user': user,
            'active_dates': <String>{date},
          };
        }
      }

      // Filter out users with 0 total minutes
      final validUsers = userTotals.values
          .where((userTotal) => (userTotal['total_minutes'] as int) > 0)
          .toList();

      // Convert to list and sort by total minutes
      validUsers.sort((a, b) => (b['total_minutes'] as int).compareTo(a['total_minutes'] as int));
      
      // Take only the requested limit
      final limitedUsers = validUsers.take(limit).toList();

      if (kDebugMode) {
        print('Fallback processed: ${validUsers.length} valid users, showing ${limitedUsers.length}');
        for (int i = 0; i < limitedUsers.length && i < 3; i++) {
          final userTotal = limitedUsers[i];
          final user = userTotal['user'] as Map<String, dynamic>;
          print('  ${i + 1}. ${user['name']} - ${userTotal['total_minutes']}min (${userTotal['active_dates'].length} days)');
        }
      }

      final entries = <LeaderboardEntry>[];
      int rank = 1;

      for (final userTotal in limitedUsers) {
        final user = userTotal['user'] as Map<String, dynamic>;
        final activeDates = userTotal['active_dates'] as Set<String>;
        
        // Ensure proper name handling from database
        String userName = (user['name'] as String?) ?? 'Unknown User';
        if (userName.trim().isEmpty) {
          userName = 'Unknown User';
        }
        
        // Handle wakatime_username - convert empty strings to null for proper fallback
        String? wakatimeUsername = user['wakatime_username'] as String?;
        if (wakatimeUsername != null && wakatimeUsername.trim().isEmpty) {
          wakatimeUsername = null;
        }
        
        final entry = LeaderboardEntry(
          rank: rank,
          userId: userTotal['user_id'],
          userName: userName,
          avatarUrl: user['avatar_url'],
          wakatimeUsername: wakatimeUsername,
          totalMinutes: userTotal['total_minutes'] ?? 0,
          activeDays: activeDates.length,
          weekStart: actualWeekStart,
        );
        entries.add(entry);
        rank++;
      }

      if (kDebugMode) {
        print('Fallback final entries: ${entries.length}');
        for (final entry in entries.take(3)) {
          print('  Fallback Entry: userName="${entry.userName}", wakatimeUsername="${entry.wakatimeUsername}", displayName="${entry.displayName}"');
        }
      }

      return entries;
    } catch (e) {
      if (kDebugMode) {
        print('Leaderboard fallback query failed: $e');
      }
      throw Exception('Failed to fetch leaderboard: $e');
    }
  }

  /// Get user's current rank and stats
  Future<UserRankInfo?> getUserRank({
    String? userId,
    DateTime? weekStart,
    LeaderboardMode mode = LeaderboardMode.combined,
  }) async {
    try {
      final actualUserId = userId ?? _authService.currentUser?.id;
      if (actualUserId == null) return null;

      final actualWeekStart = weekStart ?? _getWeekStart();
      final weekEnd = actualWeekStart.add(const Duration(days: 6));

      // Get user's total minutes for the week
      var userQuery = _supabase
          .from('daily_stats')
          .select('minutes_coded')
          .eq('user_id', actualUserId)
          .gte('date', actualWeekStart.toIso8601String().split('T')[0])
          .lte('date', weekEnd.toIso8601String().split('T')[0]);

      if (mode == LeaderboardMode.wakatimeOnly) {
        userQuery = userQuery.eq('source', 'wakatime');
      }

      final userResults = await userQuery;
      final userMinutes = userResults.fold<int>(0, (sum, row) => sum + (row['minutes_coded'] as int? ?? 0));
      final userActiveDays = userResults.length;

      if (userMinutes == 0) {
        return UserRankInfo(
          userId: actualUserId,
          rank: 0,
          totalMinutes: 0,
          activeDays: 0,
          totalUsers: 0,
          weekStart: actualWeekStart,
        );
      }

      // Count users with more minutes (to determine rank)
      var rankQuery = _supabase
          .from('daily_stats')
          .select('user_id, minutes_coded')
          .gte('date', actualWeekStart.toIso8601String().split('T')[0])
          .lte('date', weekEnd.toIso8601String().split('T')[0]);

      if (mode == LeaderboardMode.wakatimeOnly) {
        rankQuery = rankQuery.eq('source', 'wakatime');
      }

      final allUsersResult = await rankQuery;
      
      // Group by user and sum minutes
      final Map<String, int> userTotals = {};
      for (final row in allUsersResult) {
        final userId = row['user_id'] as String;
        final minutes = row['minutes_coded'] as int? ?? 0;
        userTotals[userId] = (userTotals[userId] ?? 0) + minutes;
      }
      
      // Remove users with 0 minutes
      userTotals.removeWhere((key, value) => value <= 0);
      
      // Sort users by total minutes descending
      final sortedUsers = userTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      int rank = 1;
      int totalUsers = sortedUsers.length;
      
      for (final entry in sortedUsers) {
        if (entry.key == actualUserId) {
          break;
        }
        rank++;
      }

      return UserRankInfo(
        userId: actualUserId,
        rank: rank,
        totalMinutes: userMinutes,
        activeDays: userActiveDays,
        totalUsers: totalUsers,
        weekStart: actualWeekStart,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Failed to get user rank: $e');
      }
      return null;
    }
  }

  /// Get historical leaderboard data for charts/trends
  Future<List<WeeklyLeaderboardSummary>> getHistoricalLeaderboards({
    int weekCount = 4,
    LeaderboardMode mode = LeaderboardMode.combined,
  }) async {
    try {
      final summaries = <WeeklyLeaderboardSummary>[];
      final currentWeekStart = _getWeekStart();

      for (int i = 0; i < weekCount; i++) {
        final weekStart = currentWeekStart.subtract(Duration(days: i * 7));
        final weekEnd = weekStart.add(const Duration(days: 6));

        // Get top performer and total stats for this week
        final topEntry = await getWeeklyLeaderboard(
          weekStart: weekStart,
          mode: mode,
          limit: 1,
        );

        // Get total participants for this week
        var participantsQuery = _supabase
            .from('daily_stats')
            .select('user_id')
            .gte('date', weekStart.toIso8601String().split('T')[0])
            .lte('date', weekEnd.toIso8601String().split('T')[0]);

        if (mode == LeaderboardMode.wakatimeOnly) {
          participantsQuery = participantsQuery.eq('source', 'wakatime');
        }

        final participants = await participantsQuery;
        
        // Count unique participants
        final uniqueParticipants = participants
            .map((row) => row['user_id'])
            .toSet()
            .length;

        final summary = WeeklyLeaderboardSummary(
          weekStart: weekStart,
          totalParticipants: uniqueParticipants,
          topPerformer: topEntry.isNotEmpty ? topEntry.first : null,
          totalMinutes: topEntry.isNotEmpty ? topEntry.first.totalMinutes : 0,
        );

        summaries.add(summary);
      }

      return summaries.reversed.toList(); // Return chronologically
    } catch (e) {
      if (kDebugMode) {
        print('Failed to get historical leaderboards: $e');
      }
      return [];
    }
  }

  /// Update/recalculate leaderboard data (for maintenance)
  Future<void> updateWeeklyLeaderboard({
    String? userId,
    DateTime? weekStart,
  }) async {
    try {
      final actualWeekStart = weekStart ?? _getWeekStart();
      
      // This could be used to pre-calculate and cache leaderboard data
      // For now, we rely on real-time queries
      if (kDebugMode) {
        print('Leaderboard update requested for week ${actualWeekStart.toIso8601String().split('T')[0]}');
      }
      
      // In a production app, you might want to:
      // 1. Pre-calculate weekly totals
      // 2. Cache results in a separate table
      // 3. Use this method to refresh the cache
    } catch (e) {
      if (kDebugMode) {
        print('Failed to update leaderboard: $e');
      }
    }
  }

  /// Get leaderboard statistics
  Future<LeaderboardStats> getLeaderboardStats({
    DateTime? weekStart,
    LeaderboardMode mode = LeaderboardMode.combined,
  }) async {
    try {
      final actualWeekStart = weekStart ?? _getWeekStart();
      final weekEnd = actualWeekStart.add(const Duration(days: 6));

      var statsQuery = _supabase
          .from('daily_stats')
          .select('user_id, minutes_coded')
          .gte('date', actualWeekStart.toIso8601String().split('T')[0])
          .lte('date', weekEnd.toIso8601String().split('T')[0]);

      if (mode == LeaderboardMode.wakatimeOnly) {
        statsQuery = statsQuery.eq('source', 'wakatime');
      }

      final result = await statsQuery;

      final userTotals = <String, int>{};
      int totalMinutes = 0;

      for (final row in result) {
        final userId = row['user_id'] as String;
        final minutes = row['minutes_coded'] as int;
        
        userTotals[userId] = (userTotals[userId] ?? 0) + minutes;
        totalMinutes += minutes;
      }

      final activeUsers = userTotals.values.where((total) => total > 0).length;
      final averageMinutes = activeUsers > 0 ? totalMinutes ~/ activeUsers : 0;

      return LeaderboardStats(
        totalParticipants: activeUsers,
        totalMinutes: totalMinutes,
        averageMinutes: averageMinutes,
        weekStart: actualWeekStart,
        mode: mode,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Failed to get leaderboard stats: $e');
      }
      return LeaderboardStats(
        totalParticipants: 0,
        totalMinutes: 0,
        averageMinutes: 0,
        weekStart: weekStart ?? _getWeekStart(),
        mode: mode,
      );
    }
  }

  /// Helper method to get the start of current week (Monday)
  DateTime _getWeekStart() {
    final now = DateTime.now();
    final weekday = now.weekday; // 1 = Monday, 7 = Sunday
    return now.subtract(Duration(days: weekday - 1)).copyWith(
      hour: 0,
      minute: 0,
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
  }

  /// Get week range string for display
  String getWeekRangeString(DateTime weekStart) {
    final weekEnd = weekStart.add(const Duration(days: 6));
    final formatter = (DateTime date) {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                     'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}';
    };

    return '${formatter(weekStart)} - ${formatter(weekEnd)}';
  }

  /// Check if current week has ended (for historical view)
  bool isCurrentWeek(DateTime weekStart) {
    final currentWeekStart = _getWeekStart();
    return weekStart.isAtSameMomentAs(currentWeekStart);
  }

  /// Debug method to analyze leaderboard data issues
  Future<Map<String, dynamic>> debugLeaderboardData({
    DateTime? weekStart,
    LeaderboardMode mode = LeaderboardMode.combined,
  }) async {
    try {
      final actualWeekStart = weekStart ?? _getWeekStart();
      final weekEnd = actualWeekStart.add(const Duration(days: 6));

      // Try RPC debug function first
      Map<String, dynamic> debugInfo = {
        'week_start': actualWeekStart.toIso8601String().split('T')[0],
        'week_end': weekEnd.toIso8601String().split('T')[0],
        'mode': mode.name,
      };

      try {
        final result = await _supabase.rpc('get_weekly_leaderboard_debug', params: {
          'week_start_date': actualWeekStart.toIso8601String().split('T')[0],
          'week_end_date': weekEnd.toIso8601String().split('T')[0],
          'source_filter': mode == LeaderboardMode.wakatimeOnly ? 'wakatime' : null,
          'entry_limit': 50,
        });

        debugInfo['rpc_debug_success'] = true;
        debugInfo['rpc_debug_results'] = result.length;
        debugInfo['rpc_debug_data'] = result.take(5).toList();
      } catch (rpcError) {
        debugInfo['rpc_debug_success'] = false;
        debugInfo['rpc_debug_error'] = rpcError.toString();
      }

      // Get raw data from standard query
      var rawQuery = _supabase
          .from('daily_stats')
          .select('''
            user_id,
            minutes_coded,
            date,
            source,
            users!inner(name, avatar_url, wakatime_username, wakatime_id)
          ''')
          .gte('date', actualWeekStart.toIso8601String().split('T')[0])
          .lte('date', weekEnd.toIso8601String().split('T')[0])
          .gt('minutes_coded', 0);

      if (mode == LeaderboardMode.wakatimeOnly) {
        rawQuery = rawQuery.eq('source', 'wakatime');
      }

      final rawResult = await rawQuery;
      
      debugInfo['raw_query_success'] = true;
      debugInfo['raw_records_count'] = rawResult.length;
      
      // Analyze users
      final userStats = <String, Map<String, dynamic>>{};
      for (final row in rawResult) {
        final userId = row['user_id'] as String;
        final user = row['users'] as Map<String, dynamic>;
        
        if (!userStats.containsKey(userId)) {
          userStats[userId] = {
            'name': user['name'],
            'wakatime_username': user['wakatime_username'],
            'wakatime_id': user['wakatime_id'],
            'total_minutes': 0,
            'sources': <String>{},
            'active_dates': <String>{},
          };
        }
        
        userStats[userId]!['total_minutes'] += row['minutes_coded'] as int;
        userStats[userId]!['sources'].add(row['source']);
        userStats[userId]!['active_dates'].add(row['date']);
      }
      
      debugInfo['unique_users'] = userStats.length;
      debugInfo['user_breakdown'] = userStats.values.map((stats) => {
        'name': stats['name'],
        'wakatime_username': stats['wakatime_username'],
        'has_wakatime': stats['wakatime_id'] != null,
        'total_minutes': stats['total_minutes'],
        'sources': (stats['sources'] as Set<String>).toList(),
        'active_days': (stats['active_dates'] as Set<String>).length,
      }).toList();

      return debugInfo;
    } catch (e) {
      return {
        'error': e.toString(),
        'week_start': weekStart?.toIso8601String().split('T')[0],
        'mode': mode.name,
      };
    }
  }
}