import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/goal_model.dart';
import 'local_goal_service.dart';

enum GoalListState {
  loading,
  loaded,
  error,
  empty,
}

class GoalProvider extends ChangeNotifier {
  final LocalGoalService _goalService = LocalGoalService();

  // State variables
  GoalListState _state = GoalListState.loading;
  List<GoalModel> _goals = [];
  List<GoalModel> _filteredGoals = [];
  String? _errorMessage;
  bool _isCreating = false;
  bool _isUpdating = false;
  
  // Operation locks to prevent concurrent operations
  bool _isLoadingLocked = false;
  bool _isCreatingLocked = false;

  // Filter and search state
  bool _showActiveOnly = true;
  String? _categoryFilter;
  GoalPriority? _priorityFilter;
  String _searchQuery = '';
  Timer? _searchDebounceTimer;

  // Progress summary
  Map<String, dynamic>? _progressSummary;

  // Getters
  GoalListState get state => _state;
  List<GoalModel> get goals => _filteredGoals;
  List<GoalModel> get allGoals => _goals;
  String? get errorMessage => _errorMessage;
  bool get isCreating => _isCreating;
  bool get isUpdating => _isUpdating;
  bool get isLoading => _state == GoalListState.loading;
  bool get isEmpty => _state == GoalListState.empty;
  bool get hasError => _state == GoalListState.error;

  // Filter getters
  bool get showActiveOnly => _showActiveOnly;
  String? get categoryFilter => _categoryFilter;
  GoalPriority? get priorityFilter => _priorityFilter;
  String get searchQuery => _searchQuery;

  // Progress summary getter
  Map<String, dynamic>? get progressSummary => _progressSummary;

  // Convenience getters
  List<GoalModel> get activeGoals => _goals.where((g) => g.isActive).toList();
  List<GoalModel> get completedGoals => _goals.where((g) => g.isCompleted).toList();
  List<GoalModel> get highPriorityGoals => _goals.where((g) => g.priority == GoalPriority.high).toList();
  List<GoalModel> get upcomingDeadlines => _goals.where((g) => g.isDeadlineApproaching).toList();
  List<GoalModel> get overdueGoals => _goals.where((g) => g.isOverdue).toList();

  int get totalActiveGoals => activeGoals.length;
  int get totalCompletedGoals => completedGoals.length;
  int get totalHighPriorityGoals => highPriorityGoals.length;

  bool _isDisposed = false;
  
  GoalProvider() {
    _initializeProvider();
  }
  
  @override
  void dispose() {
    _isDisposed = true;
    _searchDebounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeProvider() async {
    await loadGoals();
  }

  // Load goals from service with better loading management and locks
  Future<void> loadGoals({bool forceRefresh = false}) async {
    // Prevent concurrent loading operations
    if (_isLoadingLocked && !forceRefresh) return;
    
    try {
      _isLoadingLocked = true;
      _clearError();
      
      // Only show loading state if we don't have cached data
      if (_goals.isEmpty || forceRefresh) {
        _state = GoalListState.loading;
        if (!_isDisposed) notifyListeners();
      }

      _goals = await _goalService.getGoals(activeOnly: false);
      
      _applyFilters();
      
      if (_goals.isEmpty) {
        _state = GoalListState.empty;
      } else {
        _state = GoalListState.loaded;
      }

      if (!_isDisposed) notifyListeners();
      
      // Load progress summary in background to avoid blocking UI
      _loadProgressSummary().then((_) {
        if (!_isDisposed) notifyListeners();
      }).catchError((e) {
        // Silently handle progress summary errors to avoid breaking the UI
        debugPrint('Failed to load progress summary: $e');
      });

    } catch (e) {
      _handleError(e);
    } finally {
      _isLoadingLocked = false;
    }
  }

  // Create new goal with optimized state updates and locks
  Future<GoalModel?> createGoal(CreateGoalRequest request) async {
    // Prevent concurrent create operations
    if (_isCreatingLocked) {
      throw Exception('Another goal creation is in progress');
    }
    
    try {
      _isCreatingLocked = true;
      _clearError();
      _isCreating = true;
      if (!_isDisposed) notifyListeners();

      final newGoal = await _goalService.createGoal(request);
      
      // Optimistically update UI first
      _goals.insert(0, newGoal); // Add to beginning of list
      
      if (_state == GoalListState.empty) {
        _state = GoalListState.loaded;
      }
      
      _applyFilters();
      _isCreating = false;
      if (!_isDisposed) notifyListeners();
      
      // Load progress summary in background
      _loadProgressSummary().then((_) {
        if (!_isDisposed) notifyListeners();
      }).catchError((e) {
        debugPrint('Failed to load progress summary after goal creation: $e');
      });

      return newGoal;

    } catch (e) {
      _isCreating = false;
      _handleError(e);
      return null;
    } finally {
      _isCreatingLocked = false;
    }
  }

  // Update existing goal with better error handling
  Future<GoalModel?> updateGoal(String goalId, {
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
      _clearError();
      _isUpdating = true;
      if (!_isDisposed) notifyListeners();

      final updatedGoal = await _goalService.updateGoal(
        goalId,
        title: title,
        description: description,
        priority: priority,
        targetHours: targetHours,
        timeframe: timeframe,
        category: category,
        deadline: deadline,
        isActive: isActive,
      );

      // Update in local list
      final index = _goals.indexWhere((g) => g.id == goalId);
      if (index != -1) {
        _goals[index] = updatedGoal;
      }

      _applyFilters();
      _isUpdating = false;
      if (!_isDisposed) notifyListeners();
      
      // Load progress summary in background
      _loadProgressSummary().then((_) {
        if (!_isDisposed) notifyListeners();
      }).catchError((e) {
        debugPrint('Failed to load progress summary after goal update: $e');
      });

      return updatedGoal;

    } catch (e) {
      _isUpdating = false;
      _handleError(e);
      return null;
    }
  }

  // Delete goal (soft delete)
  Future<bool> deleteGoal(String goalId) async {
    try {
      _clearError();
      await _goalService.deleteGoal(goalId);

      // Update local list
      final index = _goals.indexWhere((g) => g.id == goalId);
      if (index != -1) {
        _goals[index] = _goals[index].copyWith(isActive: false);
      }

      await _loadProgressSummary();
      _applyFilters();
      notifyListeners();

      return true;

    } catch (e) {
      _handleError(e);
      return false;
    }
  }

  // Toggle goal status
  Future<bool> toggleGoalStatus(String goalId) async {
    try {
      _clearError();
      final updatedGoal = await _goalService.toggleGoalStatus(goalId);

      // Update in local list
      final index = _goals.indexWhere((g) => g.id == goalId);
      if (index != -1) {
        _goals[index] = updatedGoal;
      }

      await _loadProgressSummary();
      _applyFilters();
      notifyListeners();

      return true;

    } catch (e) {
      _handleError(e);
      return false;
    }
  }

  // Get single goal
  Future<GoalModel?> getGoal(String goalId) async {
    try {
      _clearError();
      return await _goalService.getGoal(goalId);
    } catch (e) {
      _handleError(e);
      return null;
    }
  }

  // Search goals with debouncing
  void searchGoals(String query) {
    _searchDebounceTimer?.cancel();
    
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (_searchQuery != query) {
        _searchQuery = query;
        _applyFilters();
        notifyListeners();
      }
    });
  }
  
  // Immediate search for clearing
  void searchGoalsImmediate(String query) {
    _searchDebounceTimer?.cancel();
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  // Filter by active status
  void setShowActiveOnly(bool activeOnly) {
    _showActiveOnly = activeOnly;
    _applyFilters();
    notifyListeners();
  }

  // Filter by category
  void setCategoryFilter(String? category) {
    _categoryFilter = category;
    _applyFilters();
    notifyListeners();
  }

  // Filter by priority
  void setPriorityFilter(GoalPriority? priority) {
    _priorityFilter = priority;
    _applyFilters();
    notifyListeners();
  }

  // Clear all filters
  void clearFilters() {
    _searchQuery = '';
    _categoryFilter = null;
    _priorityFilter = null;
    _showActiveOnly = true;
    _applyFilters();
    notifyListeners();
  }

  // Apply current filters to goals list
  void _applyFilters() {
    List<GoalModel> filtered = List.from(_goals);

    // Filter by active status
    if (_showActiveOnly) {
      filtered = filtered.where((g) => g.isActive).toList();
    }

    // Filter by category
    if (_categoryFilter != null) {
      filtered = filtered.where((g) => g.category == _categoryFilter).toList();
    }

    // Filter by priority
    if (_priorityFilter != null) {
      filtered = filtered.where((g) => g.priority == _priorityFilter).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((g) =>
          g.title.toLowerCase().contains(query) ||
          (g.description?.toLowerCase().contains(query) ?? false)).toList();
    }

    _filteredGoals = filtered;

    // Update state if needed
    if (filtered.isEmpty && _goals.isNotEmpty) {
      // Filtered result is empty but we have goals (just filtered out)
      // Keep current state
    } else if (filtered.isEmpty && _goals.isEmpty) {
      _state = GoalListState.empty;
    } else if (filtered.isNotEmpty) {
      _state = GoalListState.loaded;
    }
  }

  // Get available categories
  Future<List<String>> getCategories() async {
    try {
      return await _goalService.getGoalCategories();
    } catch (e) {
      return [];
    }
  }

  // Get upcoming deadlines
  Future<List<GoalModel>> getUpcomingDeadlines() async {
    try {
      return await _goalService.getUpcomingDeadlines();
    } catch (e) {
      return [];
    }
  }

  // Load progress summary with timeout
  Future<void> _loadProgressSummary() async {
    try {
      _progressSummary = await _goalService.getGoalsProgressSummary()
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      _progressSummary = null;
      debugPrint('Failed to load progress summary: $e');
    }
  }

  // Sort goals
  void sortGoals(GoalSortOption sortOption) {
    switch (sortOption) {
      case GoalSortOption.createdDate:
        _filteredGoals.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case GoalSortOption.priority:
        _filteredGoals.sort((a, b) {
          final priorityOrder = {
            GoalPriority.high: 3,
            GoalPriority.medium: 2,
            GoalPriority.low: 1,
          };
          return priorityOrder[b.priority]!.compareTo(priorityOrder[a.priority]!);
        });
        break;
      case GoalSortOption.progress:
        _filteredGoals.sort((a, b) => b.progressPercentage.compareTo(a.progressPercentage));
        break;
      case GoalSortOption.deadline:
        _filteredGoals.sort((a, b) {
          if (a.deadline == null && b.deadline == null) return 0;
          if (a.deadline == null) return 1;
          if (b.deadline == null) return -1;
          return a.deadline!.compareTo(b.deadline!);
        });
        break;
      case GoalSortOption.alphabetical:
        _filteredGoals.sort((a, b) => a.title.compareTo(b.title));
        break;
    }
    notifyListeners();
  }

  // Handle errors with better state management
  void _handleError(dynamic error) {
    _errorMessage = error.toString();
    _state = GoalListState.error;
    _isCreating = false;
    _isUpdating = false;
    _isLoadingLocked = false;
    _isCreatingLocked = false;
    
    debugPrint('GoalProvider Error: ${error.toString()}');
    
    if (!_isDisposed) notifyListeners();
  }

  // Clear error message
  void _clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearError() {
    _clearError();
  }

  // Refresh all data
  Future<void> refresh() async {
    await loadGoals(forceRefresh: true);
  }

  // Get goals for timer selection (active goals only)
  List<GoalModel> get goalsForTimer {
    return activeGoals
        .where((g) => !g.isCompleted)
        .toList()
      ..sort((a, b) {
        // Sort by priority, then by creation date
        if (a.priority != b.priority) {
          final priorityOrder = {
            GoalPriority.high: 3,
            GoalPriority.medium: 2,
            GoalPriority.low: 1,
          };
          return priorityOrder[b.priority]!.compareTo(priorityOrder[a.priority]!);
        }
        return b.createdAt.compareTo(a.createdAt);
      });
  }
}

enum GoalSortOption {
  createdDate,
  priority,
  progress,
  deadline,
  alphabetical,
}

extension GoalSortOptionExtension on GoalSortOption {
  String get displayName {
    switch (this) {
      case GoalSortOption.createdDate:
        return 'Created Date';
      case GoalSortOption.priority:
        return 'Priority';
      case GoalSortOption.progress:
        return 'Progress';
      case GoalSortOption.deadline:
        return 'Deadline';
      case GoalSortOption.alphabetical:
        return 'Alphabetical';
    }
  }
}