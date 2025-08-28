import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/goal_provider.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';
import '../widgets/goal_card.dart';
import '../widgets/goal_progress_summary.dart';
import 'create_goal_screen.dart';
import 'goal_detail_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // Load goals when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final goalProvider = context.read<GoalProvider>();
      if (goalProvider.goals.isEmpty) {
        goalProvider.loadGoals();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      body: SafeArea(
        child: Consumer<GoalProvider>(
          builder: (context, goalProvider, child) {
            return Column(
              children: [
                // Header with search and actions
                _buildHeader(goalProvider),
                
                // Tab bar
                _buildTabBar(goalProvider),
                
                // Main content
                Expanded(
                  child: _buildContent(goalProvider),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(GoalProvider goalProvider) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        border: Border(
          bottom: BorderSide(
            color: ThemeConstants.border.withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title and actions
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Goals',
                      style: ThemeConstants.headlineLarge.copyWith(
                        color: ThemeConstants.foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${goalProvider.totalActiveGoals} active goals',
                      style: ThemeConstants.bodyMedium.copyWith(
                        color: ThemeConstants.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Filter button
              IconButton(
                onPressed: () => _showFilterSheet(context, goalProvider),
                icon: Icon(
                  LucideIcons.filter,
                  color: goalProvider.categoryFilter != null || 
                         goalProvider.priorityFilter != null
                    ? ThemeConstants.primary
                    : ThemeConstants.mutedForeground,
                ),
              ),
              
              // Sort button
              IconButton(
                onPressed: () => _showSortSheet(context, goalProvider),
                icon: const Icon(
                  LucideIcons.arrowUpDown,
                  color: ThemeConstants.mutedForeground,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Search bar with plus button
          Row(
            children: [
              // Search bar (85%)
              Expanded(
                flex: 85,
                child: TextField(
                  controller: _searchController,
                  onChanged: goalProvider.searchGoals,
                  decoration: InputDecoration(
                    hintText: 'Search goals...',
                    prefixIcon: const Icon(LucideIcons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            goalProvider.searchGoalsImmediate('');
                          },
                          icon: const Icon(LucideIcons.x),
                        )
                      : null,
                    filled: true,
                    fillColor: ThemeConstants.muted.withOpacity(0.3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(width: 12),
              
              // Plus button (15%)
              Expanded(
                flex: 15,
                child: Container(
                  height: 56, // Match TextField height
                  decoration: BoxDecoration(
                    color: ThemeConstants.primary,
                    borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                  ),
                  child: IconButton(
                    onPressed: () => _navigateToCreateGoal(context),
                    icon: const Icon(
                      LucideIcons.plus,
                      color: ThemeConstants.primaryForeground,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(GoalProvider goalProvider) {
    return Container(
      color: ThemeConstants.background,
      child: TabBar(
        controller: _tabController,
        labelColor: ThemeConstants.primary,
        unselectedLabelColor: ThemeConstants.mutedForeground,
        indicatorColor: ThemeConstants.primary,
        indicatorWeight: 3,
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.target, size: 16),
                const SizedBox(width: 8),
                Text('Active (${goalProvider.totalActiveGoals})'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.checkCircle, size: 16),
                const SizedBox(width: 8),
                Text('Completed (${goalProvider.totalCompletedGoals})'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.alertTriangle, size: 16),
                const SizedBox(width: 8),
                Text('Priority (${goalProvider.totalHighPriorityGoals})'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(GoalProvider goalProvider) {
    if (goalProvider.isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading goals...'),
          ],
        ),
      );
    }

    if (goalProvider.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.alertCircle,
              size: 64,
              color: ThemeConstants.destructive,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading goals',
              style: ThemeConstants.titleLarge.copyWith(
                color: ThemeConstants.foreground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              goalProvider.errorMessage ?? 'Unknown error occurred',
              style: ThemeConstants.bodyMedium.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => goalProvider.refresh(),
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _buildGoalsList(goalProvider.activeGoals, goalProvider, showEmpty: true),
        _buildGoalsList(goalProvider.completedGoals, goalProvider),
        _buildGoalsList(goalProvider.highPriorityGoals, goalProvider),
      ],
    );
  }

  Widget _buildGoalsList(
    List<GoalModel> goals, 
    GoalProvider goalProvider,
    {bool showEmpty = false}
  ) {
    if (goals.isEmpty && showEmpty) {
      return _buildEmptyState();
    }

    if (goals.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.inbox,
              size: 64,
              color: ThemeConstants.mutedForeground.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No goals found',
              style: ThemeConstants.titleMedium.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => goalProvider.refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        itemCount: goals.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final goal = goals[index];
          return GoalCard(
            goal: goal,
            onTap: () => _navigateToGoalDetail(context, goal),
            onToggleStatus: () => goalProvider.toggleGoalStatus(goal.id),
            onDelete: () => _showDeleteConfirmation(context, goal, goalProvider),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: ThemeConstants.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.target,
                size: 60,
                color: ThemeConstants.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Goals Yet',
              style: ThemeConstants.headlineMedium.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Create your first goal to start tracking your progress and stay motivated.',
              style: ThemeConstants.bodyLarge.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _navigateToCreateGoal(context),
                icon: const Icon(LucideIcons.plus),
                label: const Text('Create Your First Goal'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeConstants.primary,
                  foregroundColor: ThemeConstants.primaryForeground,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context, GoalProvider goalProvider) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Filter Goals',
                  style: ThemeConstants.titleLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    goalProvider.clearFilters();
                    Navigator.pop(context);
                  },
                  child: const Text('Clear All'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Priority filter
            Text(
              'Priority',
              style: ThemeConstants.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: GoalPriority.values.map((priority) {
                final isSelected = goalProvider.priorityFilter == priority;
                return FilterChip(
                  label: Text(priority.displayName),
                  selected: isSelected,
                  onSelected: (selected) {
                    goalProvider.setPriorityFilter(selected ? priority : null);
                  },
                );
              }).toList(),
            ),
            
            const SizedBox(height: 24),
            
            // Category filter (future implementation)
            // ... Add category filter when needed
            
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showSortSheet(BuildContext context, GoalProvider goalProvider) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sort Goals',
              style: ThemeConstants.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            ...GoalSortOption.values.map((option) => ListTile(
              title: Text(option.displayName),
              leading: Icon(_getSortIcon(option)),
              onTap: () {
                goalProvider.sortGoals(option);
                Navigator.pop(context);
              },
            )),
          ],
        ),
      ),
    );
  }

  IconData _getSortIcon(GoalSortOption option) {
    switch (option) {
      case GoalSortOption.createdDate:
        return LucideIcons.calendar;
      case GoalSortOption.priority:
        return LucideIcons.alertCircle;
      case GoalSortOption.progress:
        return LucideIcons.trendingUp;
      case GoalSortOption.deadline:
        return LucideIcons.clock;
      case GoalSortOption.alphabetical:
        return LucideIcons.type;
    }
  }

  void _showDeleteConfirmation(
    BuildContext context, 
    GoalModel goal, 
    GoalProvider goalProvider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Are you sure you want to delete "${goal.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await goalProvider.deleteGoal(goal.id);
              if (success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Goal deleted successfully')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeConstants.destructive,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateGoal(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CreateGoalScreen(),
      ),
    );
  }

  void _navigateToGoalDetail(BuildContext context, GoalModel goal) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GoalDetailScreen(goal: goal),
      ),
    );
  }
}