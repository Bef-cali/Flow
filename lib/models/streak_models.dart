/// Streak-related models for the Flow productivity app
/// Handles streak tracking, calculations, and data persistence

/// Represents user's streak information
class StreakInfo {
  final String userId;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;
  final DateTime updatedAt;

  const StreakInfo({
    required this.userId,
    required this.currentStreak,
    required this.longestStreak,
    this.lastActiveDate,
    required this.updatedAt,
  });

  /// Create StreakInfo from JSON (Supabase response)
  factory StreakInfo.fromJson(Map<String, dynamic> json) {
    return StreakInfo(
      userId: json['user_id'] as String,
      currentStreak: json['current_streak'] as int? ?? 0,
      longestStreak: json['longest_streak'] as int? ?? 0,
      lastActiveDate: json['last_active_date'] != null 
          ? DateTime.parse(json['last_active_date'] as String)
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Convert StreakInfo to JSON for Supabase operations
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      'last_active_date': lastActiveDate?.toIso8601String().split('T')[0],
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  StreakInfo copyWith({
    String? userId,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastActiveDate,
    DateTime? updatedAt,
  }) {
    return StreakInfo(
      userId: userId ?? this.userId,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Create empty streak info for a user
  factory StreakInfo.empty(String userId) {
    return StreakInfo(
      userId: userId,
      currentStreak: 0,
      longestStreak: 0,
      lastActiveDate: null,
      updatedAt: DateTime.now(),
    );
  }

  /// Check if user was active today
  bool get isActiveToday {
    final today = DateTime.now();
    return lastActiveDate != null &&
        lastActiveDate!.year == today.year &&
        lastActiveDate!.month == today.month &&
        lastActiveDate!.day == today.day;
  }

  /// Check if user was active yesterday
  bool get wasActiveYesterday {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return lastActiveDate != null &&
        lastActiveDate!.year == yesterday.year &&
        lastActiveDate!.month == yesterday.month &&
        lastActiveDate!.day == yesterday.day;
  }

  /// Get days since last activity
  int get daysSinceLastActivity {
    if (lastActiveDate == null) return -1;
    
    final today = DateTime.now();
    final lastDate = lastActiveDate!;
    
    // Calculate difference in days (normalize to date only, ignore time)
    final todayDate = DateTime(today.year, today.month, today.day);
    final lastActiveNormalized = DateTime(lastDate.year, lastDate.month, lastDate.day);
    
    return todayDate.difference(lastActiveNormalized).inDays;
  }

  /// Check if streak should be reset (more than 1 day gap)
  bool get shouldResetStreak {
    return daysSinceLastActivity > 1;
  }

  /// Check if streak is currently active (continues to today/yesterday)
  bool get isStreakActive {
    if (currentStreak == 0) return false;
    final daysSince = daysSinceLastActivity;
    return daysSince <= 1; // Active if last activity was today or yesterday
  }

  /// Get streak status for display
  String get streakStatus {
    if (currentStreak == 0) return 'No active streak';
    
    final status = isStreakActive ? 'streak' : 'streak (ended)';
    if (currentStreak == 1) return '1 day $status';
    return '$currentStreak day $status';
  }

  /// Get streak emoji based on current streak length
  String get streakEmoji {
    if (currentStreak == 0) return '💤';
    if (currentStreak < 3) return '🔥';
    if (currentStreak < 7) return '🚀';
    if (currentStreak < 14) return '⭐';
    if (currentStreak < 30) return '💎';
    return '👑'; // 30+ days
  }

  @override
  String toString() {
    return 'StreakInfo(userId: $userId, current: $currentStreak, longest: $longestStreak, lastActive: $lastActiveDate)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StreakInfo &&
        other.userId == userId &&
        other.currentStreak == currentStreak &&
        other.longestStreak == longestStreak &&
        other.lastActiveDate == lastActiveDate;
  }

  @override
  int get hashCode {
    return Object.hash(userId, currentStreak, longestStreak, lastActiveDate);
  }
}

/// Represents streak calculation result with metadata
class StreakCalculationResult {
  final StreakInfo streakInfo;
  final bool wasUpdated;
  final String reason;
  final List<DateTime> activeDates;

  const StreakCalculationResult({
    required this.streakInfo,
    required this.wasUpdated,
    required this.reason,
    required this.activeDates,
  });

  @override
  String toString() {
    return 'StreakCalculationResult(updated: $wasUpdated, reason: $reason, current: ${streakInfo.currentStreak})';
  }
}

/// Represents a daily activity entry for streak calculation
class DailyActivity {
  final DateTime date;
  final int totalMinutes;
  final List<String> sources;

  const DailyActivity({
    required this.date,
    required this.totalMinutes,
    required this.sources,
  });

  /// Create from daily_stats query result
  factory DailyActivity.fromDailyStats(Map<String, dynamic> json) {
    return DailyActivity(
      date: DateTime.parse(json['date'] as String),
      totalMinutes: json['minutes_coded'] as int? ?? 0,
      sources: [json['source'] as String? ?? 'unknown'],
    );
  }

  /// Check if this day counts as active (has any coding activity)
  bool get isActive => totalMinutes > 0;

  /// Get normalized date (date only, no time)
  DateTime get normalizedDate {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  String toString() {
    return 'DailyActivity(date: ${date.toIso8601String().split('T')[0]}, minutes: $totalMinutes, sources: $sources)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DailyActivity &&
        other.normalizedDate == normalizedDate &&
        other.totalMinutes == totalMinutes;
  }

  @override
  int get hashCode => Object.hash(normalizedDate, totalMinutes);
}

/// Exception thrown when streak operations fail
class StreakException implements Exception {
  final String message;
  
  StreakException(this.message);
  
  @override
  String toString() => 'StreakException: $message';
}