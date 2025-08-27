import 'package:hive/hive.dart';

part 'local_session_model.g.dart';

@HiveType(typeId: 3)
class LocalSessionModel extends HiveObject {
  @HiveField(0)
  final String sessionId;
  
  @HiveField(1)
  final String goalId;
  
  @HiveField(2)
  final DateTime startTime;
  
  @HiveField(3)
  final DateTime? endTime;
  
  @HiveField(4)
  final int durationMinutes;
  
  @HiveField(5)
  final String? notes;
  
  @HiveField(6)
  final String category;

  LocalSessionModel({
    required this.sessionId,
    required this.goalId,
    required this.startTime,
    this.endTime,
    required this.durationMinutes,
    this.notes,
    this.category = 'general',
  });

  LocalSessionModel copyWith({
    String? sessionId,
    String? goalId,
    DateTime? startTime,
    DateTime? endTime,
    int? durationMinutes,
    String? notes,
    String? category,
  }) {
    return LocalSessionModel(
      sessionId: sessionId ?? this.sessionId,
      goalId: goalId ?? this.goalId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      notes: notes ?? this.notes,
      category: category ?? this.category,
    );
  }

  // Get duration in hours
  double get durationHours => durationMinutes / 60.0;

  // Format duration as string (e.g., "1h 23m" or "45m")
  String get formattedDuration {
    final hours = durationMinutes ~/ 60;
    final remainingMinutes = durationMinutes % 60;
    
    if (hours > 0) {
      return remainingMinutes > 0 
        ? '${hours}h ${remainingMinutes}m'
        : '${hours}h';
    }
    return '${remainingMinutes}m';
  }

  // Is session today
  bool get isToday {
    final now = DateTime.now();
    return startTime.year == now.year &&
           startTime.month == now.month &&
           startTime.day == now.day;
  }

  // Is session this week
  bool get isThisWeek {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    return startTime.isAfter(startOfWeek.subtract(const Duration(days: 1)));
  }

  @override
  String toString() {
    return 'LocalSessionModel(sessionId: $sessionId, goalId: $goalId, duration: $formattedDuration)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LocalSessionModel &&
        other.sessionId == sessionId &&
        other.goalId == goalId &&
        other.startTime == startTime &&
        other.durationMinutes == durationMinutes;
  }

  @override
  int get hashCode {
    return sessionId.hashCode ^
        goalId.hashCode ^
        startTime.hashCode ^
        durationMinutes.hashCode;
  }
}