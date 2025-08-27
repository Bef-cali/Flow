import 'goal_model.dart';

enum SessionStatus {
  active,
  completed,
  paused;

  String get displayName {
    switch (this) {
      case SessionStatus.active:
        return 'Active';
      case SessionStatus.completed:
        return 'Completed';
      case SessionStatus.paused:
        return 'Paused';
    }
  }
}

class SessionModel {
  final String id;
  final String userId;
  final String? goalId;
  final DateTime startTime;
  final DateTime? endTime;
  final int? durationMinutes;
  final bool isActive;
  final String? sessionNotes;
  final String category;
  final DateTime createdAt;

  // Runtime fields (not stored in DB)
  final GoalModel? goal;
  final int? currentDurationMinutes;

  const SessionModel({
    required this.id,
    required this.userId,
    this.goalId,
    required this.startTime,
    this.endTime,
    this.durationMinutes,
    this.isActive = false,
    this.sessionNotes,
    this.category = 'general',
    required this.createdAt,
    this.goal,
    this.currentDurationMinutes,
  });

  // Create from JSON (Supabase response)
  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      goalId: json['goal_id'] as String?,
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: json['end_time'] != null 
        ? DateTime.parse(json['end_time'] as String)
        : null,
      durationMinutes: json['duration_minutes'] as int?,
      isActive: json['is_active'] as bool? ?? false,
      sessionNotes: json['session_notes'] as String?,
      category: json['category'] as String? ?? 'general',
      createdAt: DateTime.parse(json['created_at'] as String),
      goal: json['goals'] != null 
        ? GoalModel.fromJson(json['goals'] as Map<String, dynamic>)
        : null,
    );
  }

  // Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'goal_id': goalId,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'duration_minutes': durationMinutes,
      'is_active': isActive,
      'session_notes': sessionNotes,
      'category': category,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Copy with new values
  SessionModel copyWith({
    String? id,
    String? userId,
    String? goalId,
    DateTime? startTime,
    DateTime? endTime,
    int? durationMinutes,
    bool? isActive,
    String? sessionNotes,
    String? category,
    DateTime? createdAt,
    GoalModel? goal,
    int? currentDurationMinutes,
  }) {
    return SessionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      goalId: goalId ?? this.goalId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isActive: isActive ?? this.isActive,
      sessionNotes: sessionNotes ?? this.sessionNotes,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      goal: goal ?? this.goal,
      currentDurationMinutes: currentDurationMinutes ?? this.currentDurationMinutes,
    );
  }

  // Get current session status
  SessionStatus get status {
    if (isActive) return SessionStatus.active;
    if (endTime != null) return SessionStatus.completed;
    return SessionStatus.paused;
  }

  // Get actual duration (computed or stored)
  int get actualDurationMinutes {
    if (currentDurationMinutes != null) {
      return currentDurationMinutes!;
    }
    if (durationMinutes != null) {
      return durationMinutes!;
    }
    if (endTime != null) {
      return endTime!.difference(startTime).inMinutes;
    }
    return DateTime.now().difference(startTime).inMinutes;
  }

  // Get duration in hours
  double get actualDurationHours {
    return actualDurationMinutes / 60.0;
  }

  // Format duration as string (e.g., "1h 23m" or "45m")
  String get formattedDuration {
    final minutes = actualDurationMinutes;
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    
    if (hours > 0) {
      return remainingMinutes > 0 
        ? '${hours}h ${remainingMinutes}m'
        : '${hours}h';
    }
    return '${remainingMinutes}m';
  }

  // Format duration as HH:MM (e.g., "01:23")
  String get formattedTime {
    final minutes = actualDurationMinutes;
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    return '${hours.toString().padLeft(2, '0')}:${remainingMinutes.toString().padLeft(2, '0')}';
  }

  // Is session today
  bool get isToday {
    final now = DateTime.now();
    final sessionDate = startTime;
    return sessionDate.year == now.year &&
           sessionDate.month == now.month &&
           sessionDate.day == now.day;
  }

  // Is session this week
  bool get isThisWeek {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final sessionDate = startTime;
    return sessionDate.isAfter(startOfWeek.subtract(const Duration(days: 1)));
  }

  // Session date as readable string
  String get sessionDateString {
    final sessionDate = startTime;
    final now = DateTime.now();
    
    if (isToday) return 'Today';
    
    final yesterday = now.subtract(const Duration(days: 1));
    if (sessionDate.year == yesterday.year &&
        sessionDate.month == yesterday.month &&
        sessionDate.day == yesterday.day) {
      return 'Yesterday';
    }
    
    return '${sessionDate.day}/${sessionDate.month}/${sessionDate.year}';
  }

  // Start time as readable string
  String get startTimeString {
    final hour = startTime.hour;
    final minute = startTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  @override
  String toString() {
    return 'SessionModel(id: $id, duration: $formattedDuration, status: $status, goal: ${goal?.title})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionModel &&
        other.id == id &&
        other.userId == userId &&
        other.goalId == goalId &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.isActive == isActive;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        goalId.hashCode ^
        startTime.hashCode ^
        endTime.hashCode ^
        isActive.hashCode;
  }
}

// Create Session Request for new sessions
class CreateSessionRequest {
  final String? goalId;
  final String category;
  final String? sessionNotes;

  CreateSessionRequest({
    this.goalId,
    this.category = 'general',
    this.sessionNotes,
  });

  Map<String, dynamic> toJson() {
    return {
      'goal_id': goalId,
      'start_time': DateTime.now().toIso8601String(),
      'duration_minutes': null,
      'is_active': true,
      'session_notes': sessionNotes,
      'category': category,
      'created_at': DateTime.now().toIso8601String(),
    };
  }
}

// Update Session Request
class UpdateSessionRequest {
  final DateTime? endTime;
  final int? durationMinutes;
  final bool? isActive;
  final String? sessionNotes;

  UpdateSessionRequest({
    this.endTime,
    this.durationMinutes,
    this.isActive,
    this.sessionNotes,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    
    if (endTime != null) data['end_time'] = endTime!.toIso8601String();
    if (durationMinutes != null) data['duration_minutes'] = durationMinutes;
    if (isActive != null) data['is_active'] = isActive;
    if (sessionNotes != null) data['session_notes'] = sessionNotes;
    
    return data;
  }
}

// Session statistics
class SessionStats {
  final int totalSessions;
  final double totalHours;
  final double averageSessionHours;
  final int longestSessionMinutes;
  final DateTime? lastSessionDate;

  const SessionStats({
    required this.totalSessions,
    required this.totalHours,
    required this.averageSessionHours,
    required this.longestSessionMinutes,
    this.lastSessionDate,
  });

  String get formattedTotalHours {
    return '${totalHours.toStringAsFixed(1)}h';
  }

  String get formattedAverageHours {
    return '${averageSessionHours.toStringAsFixed(1)}h';
  }

  String get formattedLongestSession {
    final hours = longestSessionMinutes ~/ 60;
    final minutes = longestSessionMinutes % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}