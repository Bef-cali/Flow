/// Leaderboard modes enum
enum LeaderboardMode {
  combined,     // All sources (WakaTime + Manual + Pomodoro)
  wakatimeOnly, // WakaTime data only
}

/// Individual leaderboard entry
class LeaderboardEntry {
  final int rank;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String? wakatimeUsername;
  final int totalMinutes;
  final int activeDays;
  final DateTime weekStart;

  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.userName,
    this.avatarUrl,
    this.wakatimeUsername,
    required this.totalMinutes,
    required this.activeDays,
    required this.weekStart,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: json['rank'] ?? 0,
      userId: json['user_id'],
      userName: json['user_name'],
      avatarUrl: json['avatar_url'],
      wakatimeUsername: json['wakatime_username'],
      totalMinutes: json['total_minutes'] ?? 0,
      activeDays: json['active_days'] ?? 0,
      weekStart: DateTime.parse(json['week_start']),
    );
  }

  Map<String, dynamic> toJson() => {
    'rank': rank,
    'user_id': userId,
    'user_name': userName,
    'avatar_url': avatarUrl,
    'wakatime_username': wakatimeUsername,
    'total_minutes': totalMinutes,
    'active_days': activeDays,
    'week_start': weekStart.toIso8601String(),
  };

  /// Get total time as Duration
  Duration get totalTime => Duration(minutes: totalMinutes);

  /// Get display name with proper fallback chain
  String get displayName {
    // First, try WakaTime username if it exists and is not empty
    if (wakatimeUsername != null && wakatimeUsername!.trim().isNotEmpty) {
      return wakatimeUsername!;
    }
    
    // Fall back to user's full name if available
    if (userName.trim().isNotEmpty) {
      return userName;
    }
    
    // Last resort fallback
    return 'Unknown User';
  }

  /// Get initials for avatar
  String get initials {
    final name = displayName;
    if (name.isEmpty) return '?';
    
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else {
      return parts[0][0].toUpperCase();
    }
  }

  /// Format total time as hours and minutes
  String get formattedTime {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Get time per day average
  double get averageMinutesPerDay {
    return activeDays > 0 ? totalMinutes / activeDays : 0.0;
  }

  /// Check if user has WakaTime integration
  bool get hasWakaTime => wakatimeUsername != null;

  /// Create copy with updated rank
  LeaderboardEntry copyWith({int? rank}) {
    return LeaderboardEntry(
      rank: rank ?? this.rank,
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      wakatimeUsername: wakatimeUsername,
      totalMinutes: totalMinutes,
      activeDays: activeDays,
      weekStart: weekStart,
    );
  }
}

/// User's rank information
class UserRankInfo {
  final String userId;
  final int rank;
  final int totalMinutes;
  final int activeDays;
  final int totalUsers;
  final DateTime weekStart;

  UserRankInfo({
    required this.userId,
    required this.rank,
    required this.totalMinutes,
    required this.activeDays,
    required this.totalUsers,
    required this.weekStart,
  });

  factory UserRankInfo.fromJson(Map<String, dynamic> json) {
    return UserRankInfo(
      userId: json['user_id'],
      rank: json['rank'],
      totalMinutes: json['total_minutes'],
      activeDays: json['active_days'],
      totalUsers: json['total_users'],
      weekStart: DateTime.parse(json['week_start']),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'rank': rank,
    'total_minutes': totalMinutes,
    'active_days': activeDays,
    'total_users': totalUsers,
    'week_start': weekStart.toIso8601String(),
  };

  /// Get total time as Duration
  Duration get totalTime => Duration(minutes: totalMinutes);

  /// Format rank with suffix (1st, 2nd, 3rd, etc.)
  String get formattedRank {
    if (rank == 0) return 'Unranked';
    
    if (rank >= 11 && rank <= 13) {
      return '${rank}th';
    }
    
    switch (rank % 10) {
      case 1:
        return '${rank}st';
      case 2:
        return '${rank}nd';
      case 3:
        return '${rank}rd';
      default:
        return '${rank}th';
    }
  }

  /// Get percentile rank
  double get percentile {
    if (totalUsers == 0 || rank == 0) return 0.0;
    return ((totalUsers - rank) / totalUsers) * 100;
  }

  /// Check if user is in top percentage
  bool isInTopPercent(double percent) {
    return percentile >= (100 - percent);
  }

  /// Check if user is actively participating
  bool get isActive => totalMinutes > 0;
}

/// Weekly leaderboard summary for historical data
class WeeklyLeaderboardSummary {
  final DateTime weekStart;
  final int totalParticipants;
  final LeaderboardEntry? topPerformer;
  final int totalMinutes;

  WeeklyLeaderboardSummary({
    required this.weekStart,
    required this.totalParticipants,
    this.topPerformer,
    required this.totalMinutes,
  });

  factory WeeklyLeaderboardSummary.fromJson(Map<String, dynamic> json) {
    return WeeklyLeaderboardSummary(
      weekStart: DateTime.parse(json['week_start']),
      totalParticipants: json['total_participants'],
      topPerformer: json['top_performer'] != null 
          ? LeaderboardEntry.fromJson(json['top_performer'])
          : null,
      totalMinutes: json['total_minutes'],
    );
  }

  Map<String, dynamic> toJson() => {
    'week_start': weekStart.toIso8601String(),
    'total_participants': totalParticipants,
    'top_performer': topPerformer?.toJson(),
    'total_minutes': totalMinutes,
  };

  /// Get week end date
  DateTime get weekEnd => weekStart.add(const Duration(days: 6));

  /// Get week range string
  String get weekRange {
    final formatter = (DateTime date) {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                     'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}';
    };
    return '${formatter(weekStart)} - ${formatter(weekEnd)}';
  }

  /// Get average minutes per participant
  double get averageMinutesPerUser {
    return totalParticipants > 0 ? totalMinutes / totalParticipants : 0.0;
  }
}

/// Leaderboard statistics
class LeaderboardStats {
  final int totalParticipants;
  final int totalMinutes;
  final int averageMinutes;
  final DateTime weekStart;
  final LeaderboardMode mode;

  LeaderboardStats({
    required this.totalParticipants,
    required this.totalMinutes,
    required this.averageMinutes,
    required this.weekStart,
    required this.mode,
  });

  factory LeaderboardStats.fromJson(Map<String, dynamic> json) {
    return LeaderboardStats(
      totalParticipants: json['total_participants'],
      totalMinutes: json['total_minutes'],
      averageMinutes: json['average_minutes'],
      weekStart: DateTime.parse(json['week_start']),
      mode: LeaderboardMode.values.firstWhere(
        (m) => m.name == json['mode'],
        orElse: () => LeaderboardMode.combined,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'total_participants': totalParticipants,
    'total_participants': totalParticipants,
    'total_minutes': totalMinutes,
    'average_minutes': averageMinutes,
    'week_start': weekStart.toIso8601String(),
    'mode': mode.name,
  };

  /// Get total time as Duration
  Duration get totalTime => Duration(minutes: totalMinutes);

  /// Get average time as Duration
  Duration get averageTime => Duration(minutes: averageMinutes);

  /// Format total time
  String get formattedTotalTime {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    
    if (hours > 24) {
      final days = hours ~/ 24;
      final remainingHours = hours % 24;
      return '${days}d ${remainingHours}h';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Format average time
  String get formattedAverageTime {
    final hours = averageMinutes ~/ 60;
    final minutes = averageMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Get participation rate (placeholder - would need total user count)
  double getParticipationRate(int totalUsers) {
    return totalUsers > 0 ? (totalParticipants / totalUsers) * 100 : 0.0;
  }
}

/// Leaderboard filter options
class LeaderboardFilter {
  final LeaderboardMode mode;
  final DateTime weekStart;
  final int limit;
  final bool showOnlyFriends; // Future feature

  LeaderboardFilter({
    this.mode = LeaderboardMode.combined,
    DateTime? weekStart,
    this.limit = 50,
    this.showOnlyFriends = false,
  }) : weekStart = weekStart ?? _getCurrentWeekStart();

  static DateTime _getCurrentWeekStart() {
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

  LeaderboardFilter copyWith({
    LeaderboardMode? mode,
    DateTime? weekStart,
    int? limit,
    bool? showOnlyFriends,
  }) {
    return LeaderboardFilter(
      mode: mode ?? this.mode,
      weekStart: weekStart ?? this.weekStart,
      limit: limit ?? this.limit,
      showOnlyFriends: showOnlyFriends ?? this.showOnlyFriends,
    );
  }

  /// Get mode display name
  String get modeDisplayName {
    switch (mode) {
      case LeaderboardMode.combined:
        return 'All Sources';
      case LeaderboardMode.wakatimeOnly:
        return 'WakaTime Only';
    }
  }

  /// Get mode description
  String get modeDescription {
    switch (mode) {
      case LeaderboardMode.combined:
        return 'Includes WakaTime, manual tracking, and Pomodoro sessions';
      case LeaderboardMode.wakatimeOnly:
        return 'Only includes automatically tracked coding time from WakaTime';
    }
  }
}