import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/goal_model.dart';
import '../models/local_session_model.dart';

class LocalGoalService {
  static final LocalGoalService _instance = LocalGoalService._internal();
  factory LocalGoalService() => _instance;
  LocalGoalService._internal();

  static const String _goalsBoxName = 'goals';
  static const String _sessionsBoxName = 'local_sessions';
  
  final _uuid = const Uuid();
  
  Box<GoalModel>? _goalsBox;
  Box<LocalSessionModel>? _sessionsBox;
  
  // Progress cache to avoid expensive recalculations
  final Map<String, Map<String, double>> _progressCache = {};
  DateTime? _lastCacheUpdate;

  // Initialize Hive boxes (singleton pattern)
  Future<void> initialize() async {
    if (_goalsBox == null || !_goalsBox!.isOpen) {
      _goalsBox = await Hive.openBox<GoalModel>(_goalsBoxName);
    }
    if (_sessionsBox == null || !_sessionsBox!.isOpen) {
      _sessionsBox = await Hive.openBox<LocalSessionModel>(_sessionsBoxName);
    }
  }

  // Ensure boxes are initialized with connection reuse
  Future<Box<GoalModel>> get _goals async {
    if (_goalsBox == null || !_goalsBox!.isOpen) {
      await initialize();
    }
    return _goalsBox!;
  }

  Future<Box<LocalSessionModel>> get _sessions async {
    if (_sessionsBox == null || !_sessionsBox!.isOpen) {
      await initialize();
    }
    return _sessionsBox!;
  }

  Future<Box<LocalSessionModel>> get sessionsBox async {
    if (_sessionsBox == null || !_sessionsBox!.isOpen) {
      await initialize();
    }
    return _sessionsBox!;
  }

  // Create a new goal with cache management
  Future<GoalModel> createGoal(CreateGoalRequest request) async {
    try {
      // Validate request
      if (!request.isValid) {
        throw Exception(request.validationErrors.join(', '));
      }

      final box = await _goals;
      final goalId = _uuid.v4();
      
      final goal = GoalModel(
        id: goalId,
        userId: 'local_user', // For local storage, we use a fixed user ID
        title: request.title.trim(),
        description: request.description?.trim(),
        priority: request.priority,
        targetHours: request.targetHours,
        timeframe: request.timeframe,
        category: request.category.trim(),
        deadline: request.deadline,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await box.put(goalId, goal);
      
      // Clear caches since data has changed
      _clearProgressCache();
      _clearSummaryCache();
      
      return goal;

    } catch (e) {
      throw Exception('Failed to create goal: ${e.toString()}');
    }
  }

  // Get all goals with optimized filtering
  Future<List<GoalModel>> getGoals({
    bool activeOnly = true,
    String? category,
    GoalPriority? priority,
  }) async {
    try {
      final box = await _goals;
      
      // Get goals as iterable and apply filters in one pass
      var goals = box.values.where((goal) {
        if (activeOnly && !goal.isActive) return false;
        if (category != null && goal.category != category) return false;
        if (priority != null && goal.priority != priority) return false;
        return true;
      }).toList();

      // Sort by creation date (newest first)
      goals.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Enrich with progress data using optimized batch processing
      return await _enrichGoalsWithProgress(goals);

    } catch (e) {
      throw Exception('Failed to get goals: ${e.toString()}');
    }
  }

  // Get a single goal by ID
  Future<GoalModel?> getGoal(String goalId) async {
    try {
      final box = await _goals;
      final goal = box.get(goalId);
      
      if (goal == null) return null;

      final enrichedGoals = await _enrichGoalsWithProgress([goal]);
      return enrichedGoals.isNotEmpty ? enrichedGoals.first : null;

    } catch (e) {
      throw Exception('Failed to get goal: ${e.toString()}');
    }
  }

  // Update a goal with cache management
  Future<GoalModel> updateGoal(String goalId, {
    String? title,
    String? description,
    GoalPriority? priority,
    double? targetHours,
    GoalTimeframe? timeframe,
    String? category,
    DateTime? deadline,
    bool? isActive,
  }) async {
    try {
      final box = await _goals;
      final existingGoal = box.get(goalId);
      
      if (existingGoal == null) {
        throw Exception('Goal not found');
      }

      final updatedGoal = existingGoal.copyWith(
        title: title,
        description: description,
        priority: priority,
        targetHours: targetHours,
        timeframe: timeframe,
        category: category,
        deadline: deadline,
        isActive: isActive,
        updatedAt: DateTime.now(),
      );

      await box.put(goalId, updatedGoal);
      
      // Clear caches since data has changed
      _clearProgressCache(goalId);
      _clearSummaryCache();
      
      final enrichedGoals = await _enrichGoalsWithProgress([updatedGoal]);
      return enrichedGoals.first;

    } catch (e) {
      throw Exception('Failed to update goal: ${e.toString()}');
    }
  }

  // Delete a goal (soft delete by marking inactive)
  Future<void> deleteGoal(String goalId) async {
    try {
      await updateGoal(goalId, isActive: false);
    } catch (e) {
      throw Exception('Failed to delete goal: ${e.toString()}');
    }
  }

  // Toggle goal active status
  Future<GoalModel> toggleGoalStatus(String goalId) async {
    try {
      final goal = await getGoal(goalId);
      if (goal == null) {
        throw Exception('Goal not found');
      }

      return await updateGoal(goalId, isActive: !goal.isActive);

    } catch (e) {
      throw Exception('Failed to toggle goal status: ${e.toString()}');
    }
  }

  // Get goal categories used by user
  Future<List<String>> getGoalCategories() async {
    try {
      final box = await _goals;
      final goals = box.values.where((g) => g.isActive);
      
      final categories = goals
          .map((g) => g.category)
          .where((category) => category.isNotEmpty)
          .toSet()
          .toList();

      categories.sort();
      return categories;

    } catch (e) {
      throw Exception('Failed to get goal categories: ${e.toString()}');
    }
  }

  // Get goals progress summary with caching
  Map<String, dynamic>? _cachedSummary;
  DateTime? _lastSummaryUpdate;
  
  Future<Map<String, dynamic>> getGoalsProgressSummary() async {
    try {
      final now = DateTime.now();
      
      // Return cached summary if still valid (2 minutes)
      if (_cachedSummary != null && 
          _lastSummaryUpdate != null &&
          now.difference(_lastSummaryUpdate!).inMinutes < 2) {
        return _cachedSummary!;
      }
      
      // Get goals without enrichment for summary (more efficient)
      final box = await _goals;
      final activeGoals = box.values.where((g) => g.isActive).toList();
      
      if (activeGoals.isEmpty) {
        _cachedSummary = {
          'totalGoals': 0,
          'completedGoals': 0,
          'totalHours': 0.0,
          'completedHours': 0.0,
          'averageProgress': 0.0,
          'highPriorityGoals': 0,
          'overdueGoals': 0,
          'approachingDeadline': 0,
        };
        _lastSummaryUpdate = now;
        return _cachedSummary!;
      }

      // Calculate summary stats efficiently
      int completedGoals = 0;
      double totalHours = 0.0;
      double completedHours = 0.0;
      double totalProgress = 0.0;
      int highPriorityGoals = 0;
      int overdueGoals = 0;
      int approachingDeadline = 0;
      
      for (final goal in activeGoals) {
        totalHours += goal.targetHours;
        if (goal.completedHours != null) {
          completedHours += goal.completedHours!;
          totalProgress += goal.progressPercentage;
        }
        if (goal.isCompleted) completedGoals++;
        if (goal.priority == GoalPriority.high) highPriorityGoals++;
        if (goal.isOverdue) overdueGoals++;
        if (goal.isDeadlineApproaching) approachingDeadline++;
      }

      _cachedSummary = {
        'totalGoals': activeGoals.length,
        'completedGoals': completedGoals,
        'totalHours': totalHours,
        'completedHours': completedHours,
        'averageProgress': activeGoals.isNotEmpty ? totalProgress / activeGoals.length : 0.0,
        'highPriorityGoals': highPriorityGoals,
        'overdueGoals': overdueGoals,
        'approachingDeadline': approachingDeadline,
      };
      
      _lastSummaryUpdate = now;
      return _cachedSummary!;

    } catch (e) {
      throw Exception('Failed to get goals progress summary: ${e.toString()}');
    }
  }
  
  // Clear summary cache
  void _clearSummaryCache() {
    _cachedSummary = null;
    _lastSummaryUpdate = null;
  }

  // Link a session to a goal locally
  Future<void> linkSessionToGoal(String sessionId, String goalId, {
    required DateTime startTime,
    DateTime? endTime,
    required int durationMinutes,
    String? notes,
    String category = 'general',
  }) async {
    try {
      final box = await _sessions;
      
      final localSession = LocalSessionModel(
        sessionId: sessionId,
        goalId: goalId,
        startTime: startTime,
        endTime: endTime,
        durationMinutes: durationMinutes,
        notes: notes,
        category: category,
      );

      await box.put(sessionId, localSession);
      
      // Clear cache for this goal since progress has changed
      _clearProgressCache(goalId);

    } catch (e) {
      throw Exception('Failed to link session to goal: ${e.toString()}');
    }
  }

  // Get sessions for a specific goal
  Future<List<LocalSessionModel>> getGoalSessions(String goalId) async {
    try {
      final box = await _sessions;
      final sessions = box.values.where((s) => s.goalId == goalId).toList();
      
      // Sort by start time (newest first)
      sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
      
      return sessions;

    } catch (e) {
      throw Exception('Failed to get goal sessions: ${e.toString()}');
    }
  }

  // Get goal progress for a specific timeframe (now uses caching)
  Future<double> getGoalProgress(String goalId, GoalTimeframe timeframe) async {
    try {
      final progress = await _getCachedProgress(goalId);
      
      switch (timeframe) {
        case GoalTimeframe.daily:
          return progress['today'] ?? 0.0;
        case GoalTimeframe.weekly:
          return progress['weekly'] ?? 0.0;
        case GoalTimeframe.total:
          return progress['completed'] ?? 0.0;
      }
    } catch (e) {
      return 0.0;
    }
  }

  // Clear progress cache when sessions are updated
  void _clearProgressCache([String? goalId]) {
    if (goalId != null) {
      _progressCache.remove(goalId);
    } else {
      _progressCache.clear();
    }
    _lastCacheUpdate = DateTime.now();
  }

  // Get cached progress or calculate if not available
  Future<Map<String, double>> _getCachedProgress(String goalId) async {
    final now = DateTime.now();
    
    // Check if cache is still valid (5 minutes)
    if (_progressCache.containsKey(goalId) && 
        _lastCacheUpdate != null &&
        now.difference(_lastCacheUpdate!).inMinutes < 5) {
      return _progressCache[goalId]!;
    }

    // Calculate fresh progress
    final completedHours = await _calculateGoalProgress(goalId, GoalTimeframe.total);
    final todaysHours = await _calculateGoalProgress(goalId, GoalTimeframe.daily);
    final weeklyHours = await _calculateGoalProgress(goalId, GoalTimeframe.weekly);

    final progress = {
      'completed': completedHours,
      'today': todaysHours,
      'weekly': weeklyHours,
    };

    _progressCache[goalId] = progress;
    _lastCacheUpdate = now;
    
    return progress;
  }

  // Batch enrich goals with cached progress data
  Future<List<GoalModel>> _enrichGoalsWithProgress(List<GoalModel> goals) async {
    if (goals.isEmpty) return goals;

    // Pre-load all sessions once for efficiency
    final sessionsBox = await _sessions;
    final allSessions = sessionsBox.values.toList();
    
    final enrichedGoals = <GoalModel>[];
    
    for (final goal in goals) {
      try {
        final progress = await _getCachedProgress(goal.id);

        final enrichedGoal = goal.copyWith(
          completedHours: progress['completed'],
          todaysHours: progress['today'],
          weeklyHours: progress['weekly'],
        );

        enrichedGoals.add(enrichedGoal);
      } catch (e) {
        // If progress calculation fails, add goal without progress data
        enrichedGoals.add(goal);
      }
    }

    return enrichedGoals;
  }

  // Optimized progress calculation using pre-loaded sessions
  Future<double> _calculateGoalProgress(String goalId, GoalTimeframe timeframe) async {
    try {
      final sessionsBox = await _sessions;
      final goalSessions = sessionsBox.values.where((s) => s.goalId == goalId);
      
      DateTime startDate;
      DateTime endDate = DateTime.now();

      switch (timeframe) {
        case GoalTimeframe.daily:
          startDate = DateTime(endDate.year, endDate.month, endDate.day);
          break;
        case GoalTimeframe.weekly:
          final weekday = endDate.weekday;
          startDate = endDate.subtract(Duration(days: weekday - 1));
          startDate = DateTime(startDate.year, startDate.month, startDate.day);
          break;
        case GoalTimeframe.total:
          // Get goal creation date
          final goalsBox = await _goals;
          final goal = goalsBox.get(goalId);
          if (goal == null) return 0.0;
          startDate = goal.createdAt;
          break;
      }

      // Filter sessions by timeframe efficiently
      final filteredSessions = goalSessions.where((session) => 
          session.startTime.isAfter(startDate.subtract(const Duration(days: 1))) &&
          session.startTime.isBefore(endDate.add(const Duration(days: 1)))
      );

      final totalMinutes = filteredSessions.fold<int>(
        0,
        (sum, session) => sum + session.durationMinutes,
      );

      return totalMinutes / 60.0; // Return hours
    } catch (e) {
      return 0.0;
    }
  }

  // Get upcoming deadlines (goals due within next 7 days)
  Future<List<GoalModel>> getUpcomingDeadlines() async {
    try {
      final goals = await getGoals(activeOnly: true);
      final now = DateTime.now();
      final weekFromNow = now.add(const Duration(days: 7));

      return goals
          .where((goal) => 
              goal.deadline != null &&
              goal.deadline!.isAfter(now) &&
              goal.deadline!.isBefore(weekFromNow))
          .toList()
        ..sort((a, b) => a.deadline!.compareTo(b.deadline!));

    } catch (e) {
      throw Exception('Failed to get upcoming deadlines: ${e.toString()}');
    }
  }

  // Search goals by title or description
  Future<List<GoalModel>> searchGoals(String query) async {
    try {
      final goals = await getGoals(activeOnly: true);
      final lowercaseQuery = query.toLowerCase();

      return goals
          .where((goal) =>
              goal.title.toLowerCase().contains(lowercaseQuery) ||
              (goal.description?.toLowerCase().contains(lowercaseQuery) ?? false))
          .toList();

    } catch (e) {
      throw Exception('Failed to search goals: ${e.toString()}');
    }
  }

  // Clear all local goal data (for testing or reset)
  Future<void> clearAllData() async {
    try {
      final goalsBox = await _goals;
      final sessionsBox = await _sessions;
      
      await goalsBox.clear();
      await sessionsBox.clear();
    } catch (e) {
      throw Exception('Failed to clear local data: ${e.toString()}');
    }
  }

  // Close boxes (cleanup)
  Future<void> dispose() async {
    await _goalsBox?.close();
    await _sessionsBox?.close();
  }
}