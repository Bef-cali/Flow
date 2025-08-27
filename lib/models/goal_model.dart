import 'package:hive/hive.dart';

part 'goal_model.g.dart';

@HiveType(typeId: 0)
enum GoalPriority {
  @HiveField(0)
  high,
  @HiveField(1)
  medium,
  @HiveField(2)
  low;

  String get displayName {
    switch (this) {
      case GoalPriority.high:
        return 'High';
      case GoalPriority.medium:
        return 'Medium';
      case GoalPriority.low:
        return 'Low';
    }
  }

  String get colorHex {
    switch (this) {
      case GoalPriority.high:
        return '#c96442'; // Primary orange
      case GoalPriority.medium:
        return '#d97757'; // Medium orange
      case GoalPriority.low:
        return '#e9e6dc'; // Secondary
    }
  }
}

@HiveType(typeId: 1)
enum GoalTimeframe {
  @HiveField(0)
  daily,
  @HiveField(1)
  weekly,
  @HiveField(2)
  total;

  String get displayName {
    switch (this) {
      case GoalTimeframe.daily:
        return 'Daily';
      case GoalTimeframe.weekly:
        return 'Weekly';
      case GoalTimeframe.total:
        return 'Total';
    }
  }
}

@HiveType(typeId: 2)
class GoalModel extends HiveObject {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String userId;
  
  @HiveField(2)
  final String title;
  
  @HiveField(3)
  final String? description;
  
  @HiveField(4)
  final GoalPriority priority;
  
  @HiveField(5)
  final double targetHours;
  
  @HiveField(6)
  final GoalTimeframe timeframe;
  
  @HiveField(7)
  final String category;
  
  @HiveField(8)
  final DateTime? deadline;
  
  @HiveField(9)
  final bool isActive;
  
  @HiveField(10)
  final DateTime createdAt;
  
  @HiveField(11)
  final DateTime updatedAt;

  // Runtime calculated fields (not stored in Hive)
  final double? completedHours;
  final double? todaysHours;
  final double? weeklyHours;

  GoalModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.priority = GoalPriority.medium,
    required this.targetHours,
    this.timeframe = GoalTimeframe.total,
    this.category = 'general',
    this.deadline,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.completedHours,
    this.todaysHours,
    this.weeklyHours,
  });

  // Create from JSON (Supabase response)
  factory GoalModel.fromJson(Map<String, dynamic> json) {
    return GoalModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      priority: GoalPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => GoalPriority.medium,
      ),
      targetHours: (json['target_hours'] as num).toDouble(),
      timeframe: GoalTimeframe.values.firstWhere(
        (e) => e.name == json['timeframe'],
        orElse: () => GoalTimeframe.total,
      ),
      category: json['category'] as String? ?? 'general',
      deadline: json['deadline'] != null 
        ? DateTime.parse(json['deadline'] as String)
        : null,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      completedHours: json['completed_hours'] != null 
        ? (json['completed_hours'] as num).toDouble()
        : null,
      todaysHours: json['todays_hours'] != null 
        ? (json['todays_hours'] as num).toDouble()
        : null,
      weeklyHours: json['weekly_hours'] != null 
        ? (json['weekly_hours'] as num).toDouble()
        : null,
    );
  }

  // Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'priority': priority.name,
      'target_hours': targetHours,
      'timeframe': timeframe.name,
      'category': category,
      'deadline': deadline?.toIso8601String(),
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Copy with new values
  GoalModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    GoalPriority? priority,
    double? targetHours,
    GoalTimeframe? timeframe,
    String? category,
    DateTime? deadline,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? completedHours,
    double? todaysHours,
    double? weeklyHours,
  }) {
    return GoalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      targetHours: targetHours ?? this.targetHours,
      timeframe: timeframe ?? this.timeframe,
      category: category ?? this.category,
      deadline: deadline ?? this.deadline,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedHours: completedHours ?? this.completedHours,
      todaysHours: todaysHours ?? this.todaysHours,
      weeklyHours: weeklyHours ?? this.weeklyHours,
    );
  }

  // Calculated progress percentage (0.0 to 1.0)
  double get progressPercentage {
    if (completedHours == null) return 0.0;
    return (completedHours! / targetHours).clamp(0.0, 1.0);
  }

  // Remaining hours to complete goal
  double get remainingHours {
    if (completedHours == null) return targetHours;
    return (targetHours - completedHours!).clamp(0.0, targetHours);
  }

  // Is goal completed
  bool get isCompleted {
    return completedHours != null && completedHours! >= targetHours;
  }

  // Days until deadline
  int? get daysUntilDeadline {
    if (deadline == null) return null;
    final now = DateTime.now();
    final difference = deadline!.difference(DateTime(now.year, now.month, now.day));
    return difference.inDays;
  }

  // Is deadline approaching (within 3 days)
  bool get isDeadlineApproaching {
    final days = daysUntilDeadline;
    return days != null && days <= 3 && days >= 0;
  }

  // Is deadline overdue
  bool get isOverdue {
    final days = daysUntilDeadline;
    return days != null && days < 0;
  }

  // Display text for target based on timeframe
  String get targetDisplayText {
    switch (timeframe) {
      case GoalTimeframe.daily:
        return '${targetHours.toStringAsFixed(1)}h daily';
      case GoalTimeframe.weekly:
        return '${targetHours.toStringAsFixed(1)}h weekly';
      case GoalTimeframe.total:
        return '${targetHours.toStringAsFixed(1)}h total';
    }
  }

  // Progress display text
  String get progressDisplayText {
    final completed = completedHours ?? 0.0;
    switch (timeframe) {
      case GoalTimeframe.daily:
        final today = todaysHours ?? 0.0;
        return '${today.toStringAsFixed(1)}h / ${targetHours.toStringAsFixed(1)}h today';
      case GoalTimeframe.weekly:
        final weekly = weeklyHours ?? 0.0;
        return '${weekly.toStringAsFixed(1)}h / ${targetHours.toStringAsFixed(1)}h this week';
      case GoalTimeframe.total:
        return '${completed.toStringAsFixed(1)}h / ${targetHours.toStringAsFixed(1)}h total';
    }
  }

  @override
  String toString() {
    return 'GoalModel(id: $id, title: $title, priority: $priority, progress: ${progressPercentage * 100}%)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalModel &&
        other.id == id &&
        other.userId == userId &&
        other.title == title &&
        other.description == description &&
        other.priority == priority &&
        other.targetHours == targetHours &&
        other.timeframe == timeframe &&
        other.category == category &&
        other.deadline == deadline &&
        other.isActive == isActive;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        title.hashCode ^
        description.hashCode ^
        priority.hashCode ^
        targetHours.hashCode ^
        timeframe.hashCode ^
        category.hashCode ^
        deadline.hashCode ^
        isActive.hashCode;
  }
}

// Create Goal Request for new goals
class CreateGoalRequest {
  final String title;
  final String? description;
  final GoalPriority priority;
  final double targetHours;
  final GoalTimeframe timeframe;
  final String category;
  final DateTime? deadline;

  CreateGoalRequest({
    required this.title,
    this.description,
    this.priority = GoalPriority.medium,
    required this.targetHours,
    this.timeframe = GoalTimeframe.total,
    this.category = 'general',
    this.deadline,
  });

  // Validation
  bool get isValid =>
      title.trim().isNotEmpty &&
      targetHours > 0 &&
      targetHours <= 1000; // Reasonable upper limit

  List<String> get validationErrors {
    List<String> errors = [];
    
    if (title.trim().isEmpty) {
      errors.add('Goal title cannot be empty');
    }
    
    if (targetHours <= 0) {
      errors.add('Target hours must be greater than 0');
    }
    
    if (targetHours > 1000) {
      errors.add('Target hours cannot exceed 1000');
    }
    
    if (deadline != null && deadline!.isBefore(DateTime.now())) {
      errors.add('Deadline cannot be in the past');
    }
    
    return errors;
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title.trim(),
      'description': description?.trim(),
      'priority': priority.name,
      'target_hours': targetHours,
      'timeframe': timeframe.name,
      'category': category.trim(),
      'deadline': deadline?.toIso8601String(),
      'is_active': true,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }
}