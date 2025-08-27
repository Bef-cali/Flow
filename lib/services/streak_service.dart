import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/streak_models.dart';
import 'auth_service.dart';

/// Service for managing user streaks and calculations
/// Handles streak computation from daily_stats and persistence to streaks table
class StreakService {
  static final StreakService _instance = StreakService._internal();
  factory StreakService() => _instance;
  StreakService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  final AuthService _authService = AuthService();

  /// Get current user's streak information
  Future<StreakInfo?> getUserStreak({String? userId}) async {
    try {
      final actualUserId = userId ?? _authService.currentUser?.id;
      if (actualUserId == null) return null;

      final result = await _supabase
          .from('streaks')
          .select()
          .eq('user_id', actualUserId)
          .maybeSingle();

      if (result == null) {
        // Return empty streak info without creating database record
        // The record will be created on first calculation via upsert
        return StreakInfo.empty(actualUserId);
      }

      return StreakInfo.fromJson(result);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting user streak: $e');
      }
      throw StreakException('Failed to get user streak: $e');
    }
  }

  /// Calculate and update user's streak based on daily activity
  Future<StreakCalculationResult> calculateAndUpdateStreak({String? userId}) async {
    try {
      final actualUserId = userId ?? _authService.currentUser?.id;
      if (actualUserId == null) {
        throw StreakException('No authenticated user');
      }

      if (kDebugMode) {
        print('Calculating streak for user: $actualUserId');
      }

      // Get user's daily activities for the last 90 days
      final activities = await _getUserDailyActivities(actualUserId, days: 90);
      
      if (kDebugMode) {
        print('Found ${activities.length} daily activities for streak calculation');
      }

      // Get current streak info
      final currentStreak = await getUserStreak(userId: actualUserId) ?? 
          StreakInfo.empty(actualUserId);

      // Calculate new streak
      final calculationResult = _calculateStreakFromActivities(
        activities, 
        currentStreak,
      );

      // Update database if streak changed
      if (calculationResult.wasUpdated) {
        await _updateStreakInDatabase(calculationResult.streakInfo);
        
        if (kDebugMode) {
          print('Streak updated: ${calculationResult.reason}');
          print('New streak: current=${calculationResult.streakInfo.currentStreak}, longest=${calculationResult.streakInfo.longestStreak}');
        }
      } else if (kDebugMode) {
        print('Streak unchanged: ${calculationResult.reason}');
      }

      return calculationResult;
    } catch (e) {
      if (kDebugMode) {
        print('Error calculating streak: $e');
      }
      throw StreakException('Failed to calculate streak: $e');
    }
  }

  /// Update streak when user completes activity (called by timer/wakatime)
  Future<StreakCalculationResult> updateStreakForActivity({
    String? userId,
    DateTime? activityDate,
    int minutes = 0,
  }) async {
    try {
      final actualUserId = userId ?? _authService.currentUser?.id;
      if (actualUserId == null) {
        throw StreakException('No authenticated user');
      }

      final date = activityDate ?? DateTime.now();
      
      if (kDebugMode) {
        print('Updating streak for activity: $minutes minutes on ${date.toIso8601String().split('T')[0]}');
      }

      // Only recalculate if there are actual minutes
      if (minutes > 0) {
        return await calculateAndUpdateStreak(userId: actualUserId);
      } else {
        // Return current streak without changes
        final currentStreak = await getUserStreak(userId: actualUserId) ?? 
            StreakInfo.empty(actualUserId);
        return StreakCalculationResult(
          streakInfo: currentStreak,
          wasUpdated: false,
          reason: 'No activity minutes to process',
          activeDates: [],
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error updating streak for activity: $e');
      }
      throw StreakException('Failed to update streak for activity: $e');
    }
  }

  /// Force recalculate streak (for maintenance or corrections)
  Future<StreakCalculationResult> recalculateStreak({String? userId}) async {
    if (kDebugMode) {
      print('Force recalculating streak...');
    }
    return await calculateAndUpdateStreak(userId: userId);
  }

  /// Get user's streak history for calendar/chart display
  Future<List<DailyActivity>> getStreakHistory({
    String? userId,
    int days = 30,
  }) async {
    try {
      final actualUserId = userId ?? _authService.currentUser?.id;
      if (actualUserId == null) return [];

      return await _getUserDailyActivities(actualUserId, days: days);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting streak history: $e');
      }
      return [];
    }
  }

  /// Get user's daily activities from daily_stats table
  Future<List<DailyActivity>> _getUserDailyActivities(String userId, {int days = 90}) async {
    try {
      final endDate = DateTime.now();
      final startDate = endDate.subtract(Duration(days: days));

      final result = await _supabase
          .from('daily_stats')
          .select('date, minutes_coded, source')
          .eq('user_id', userId)
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0])
          .gt('minutes_coded', 0) // Only get days with actual activity
          .order('date', ascending: true);

      // Group by date and sum minutes from different sources
      final Map<String, DailyActivity> activitiesByDate = {};
      
      for (final row in result) {
        final dateStr = row['date'] as String;
        final minutes = row['minutes_coded'] as int;
        final source = row['source'] as String;

        if (activitiesByDate.containsKey(dateStr)) {
          // Add minutes and sources to existing date
          final existing = activitiesByDate[dateStr]!;
          activitiesByDate[dateStr] = DailyActivity(
            date: existing.date,
            totalMinutes: existing.totalMinutes + minutes,
            sources: [...existing.sources, source].toSet().toList(),
          );
        } else {
          // Create new activity for this date
          activitiesByDate[dateStr] = DailyActivity(
            date: DateTime.parse(dateStr),
            totalMinutes: minutes,
            sources: [source],
          );
        }
      }

      final activities = activitiesByDate.values.toList();
      activities.sort((a, b) => a.date.compareTo(b.date));

      return activities;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting daily activities: $e');
      }
      return [];
    }
  }

  /// Calculate streak from daily activities list
  StreakCalculationResult _calculateStreakFromActivities(
    List<DailyActivity> activities,
    StreakInfo currentStreak,
  ) {
    if (activities.isEmpty) {
      // No activities - reset streak
      final resetStreak = currentStreak.copyWith(
        currentStreak: 0,
        lastActiveDate: null,
        updatedAt: DateTime.now(),
      );
      
      return StreakCalculationResult(
        streakInfo: resetStreak,
        wasUpdated: currentStreak.currentStreak != 0,
        reason: 'No activities found - streak reset',
        activeDates: [],
      );
    }

    // Sort activities by date (most recent first for streak calculation)
    final sortedActivities = [...activities];
    sortedActivities.sort((a, b) => b.date.compareTo(a.date));

    final today = DateTime.now();
    final todayNormalized = DateTime(today.year, today.month, today.day);
    final yesterday = todayNormalized.subtract(const Duration(days: 1));

    // Find most recent activity
    final mostRecentActivity = sortedActivities.first;
    final mostRecentDate = mostRecentActivity.normalizedDate;

    int newCurrentStreak = 0;
    int newLongestStreak = currentStreak.longestStreak;
    DateTime? newLastActiveDate = mostRecentActivity.date;

    // Calculate the longest consecutive streak ending at the most recent activity
    final activeDateSet = sortedActivities
        .map((activity) => activity.normalizedDate)
        .toSet();
    
    // Count consecutive days backwards from most recent activity
    DateTime checkDate = mostRecentDate;
    while (activeDateSet.contains(checkDate)) {
      newCurrentStreak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }
    
    // Determine if the streak is currently "active" (continues to today/yesterday)
    // But don't reset the streak count - just track whether it's ongoing
    final isStreakActive = mostRecentDate == todayNormalized || mostRecentDate == yesterday;

    // Update longest streak if current exceeded it
    if (newCurrentStreak > newLongestStreak) {
      newLongestStreak = newCurrentStreak;
    }

    // Create updated streak info
    final newStreakInfo = currentStreak.copyWith(
      currentStreak: newCurrentStreak,
      longestStreak: newLongestStreak,
      lastActiveDate: newLastActiveDate,
      updatedAt: DateTime.now(),
    );

    // Check if update is needed
    final wasUpdated = currentStreak.currentStreak != newCurrentStreak ||
        currentStreak.longestStreak != newLongestStreak ||
        currentStreak.lastActiveDate?.day != newLastActiveDate?.day;

    String reason;
    if (wasUpdated) {
      if (newCurrentStreak > currentStreak.currentStreak) {
        reason = isStreakActive 
            ? 'Streak increased to $newCurrentStreak days' 
            : 'Streak calculated: $newCurrentStreak days (ended ${_formatDateAgo(mostRecentDate, todayNormalized)})';
      } else if (newCurrentStreak < currentStreak.currentStreak) {
        reason = 'Streak updated to $newCurrentStreak days';
      } else {
        reason = 'Longest streak updated to $newLongestStreak days';
      }
    } else {
      final statusText = isStreakActive ? 'active' : 'ended ${_formatDateAgo(mostRecentDate, todayNormalized)}';
      reason = 'Streak unchanged at $newCurrentStreak days ($statusText)';
    }

    return StreakCalculationResult(
      streakInfo: newStreakInfo,
      wasUpdated: wasUpdated,
      reason: reason,
      activeDates: activities.map((a) => a.date).toList(),
    );
  }


  /// Update streak in database
  Future<void> _updateStreakInDatabase(StreakInfo streakInfo) async {
    try {
      await _supabase
          .from('streaks')
          .upsert(streakInfo.toJson());
    } catch (e) {
      if (kDebugMode) {
        print('Error updating streak in database: $e');
      }
      throw StreakException('Failed to update streak in database: $e');
    }
  }

  /// Get streak statistics for multiple users (for leaderboards)
  Future<List<StreakInfo>> getTopStreaks({int limit = 10}) async {
    try {
      final result = await _supabase
          .from('streaks')
          .select('''
            *,
            users!inner(name, avatar_url)
          ''')
          .gt('current_streak', 0)
          .order('current_streak', ascending: false)
          .limit(limit);

      return result.map((row) => StreakInfo.fromJson(row)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting top streaks: $e');
      }
      return [];
    }
  }

  /// Delete user's streak data (for cleanup)
  Future<void> deleteUserStreak(String userId) async {
    try {
      await _supabase
          .from('streaks')
          .delete()
          .eq('user_id', userId);
      
      if (kDebugMode) {
        print('Deleted streak data for user: $userId');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting user streak: $e');
      }
      throw StreakException('Failed to delete user streak: $e');
    }
  }

  /// Helper method to format how long ago a date was
  String _formatDateAgo(DateTime pastDate, DateTime today) {
    final daysDifference = today.difference(pastDate).inDays;
    
    if (daysDifference == 0) return 'today';
    if (daysDifference == 1) return 'yesterday';
    if (daysDifference == 2) return '2 days ago';
    if (daysDifference < 7) return '$daysDifference days ago';
    if (daysDifference < 14) return '1 week ago';
    if (daysDifference < 30) return '${(daysDifference / 7).round()} weeks ago';
    return '${(daysDifference / 30).round()} months ago';
  }
}