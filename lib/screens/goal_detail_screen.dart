import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';
import '../constants/app_constants.dart';
import 'create_goal_screen.dart';

class GoalDetailScreen extends StatelessWidget {
  final GoalModel goal;

  const GoalDetailScreen({
    super.key,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeConstants.background,
      appBar: AppBar(
        title: Text(
          goal.title,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: ThemeConstants.background,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _navigateToEdit(context),
            icon: const Icon(LucideIcons.edit),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Goal overview card
              _buildOverviewCard(),
              
              const SizedBox(height: 24),
              
              // Progress details
              _buildProgressCard(),
              
              const SizedBox(height: 24),
              
              // Goal information
              _buildInfoCard(),
              
              const SizedBox(height: 24),
              
              // Recent sessions (placeholder for future)
              _buildRecentSessionsCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getGoalPriorityColor(goal.priority).withOpacity(0.1),
            _getGoalPriorityColor(goal.priority).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
        border: Border.all(
          color: _getGoalPriorityColor(goal.priority).withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title and priority
          Row(
            children: [
              Container(
                width: 6,
                height: 40,
                decoration: BoxDecoration(
                  color: _getGoalPriorityColor(goal.priority),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: ThemeConstants.headlineMedium.copyWith(
                        color: ThemeConstants.foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getGoalPriorityColor(goal.priority).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
                          ),
                          child: Text(
                            '${goal.priority.displayName.toUpperCase()} PRIORITY',
                            style: ThemeConstants.bodySmall.copyWith(
                              color: _getGoalPriorityColor(goal.priority),
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: ThemeConstants.muted.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
                          ),
                          child: Text(
                            goal.category.toUpperCase(),
                            style: ThemeConstants.bodySmall.copyWith(
                              color: ThemeConstants.mutedForeground,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          if (goal.description != null && goal.description!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              goal.description!,
              style: ThemeConstants.bodyLarge.copyWith(
                color: ThemeConstants.mutedForeground,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeConstants.foreground.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.trendingUp,
                color: ThemeConstants.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Progress',
                style: ThemeConstants.titleLarge.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Progress circle and details
          Row(
            children: [
              // Progress circle
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  children: [
                    CircularProgressIndicator(
                      value: goal.progressPercentage,
                      strokeWidth: 8,
                      backgroundColor: ThemeConstants.muted.withOpacity(0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getGoalPriorityColor(goal.priority),
                      ),
                    ),
                    Center(
                      child: Text(
                        '${(goal.progressPercentage * 100).round()}%',
                        style: ThemeConstants.headlineSmall.copyWith(
                          color: ThemeConstants.foreground,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(width: 24),
              
              // Progress details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressItem(
                      label: 'Target',
                      value: goal.targetDisplayText,
                    ),
                    const SizedBox(height: 8),
                    _buildProgressItem(
                      label: 'Completed',
                      value: '${(goal.completedHours ?? 0.0).toStringAsFixed(1)}h',
                    ),
                    const SizedBox(height: 8),
                    _buildProgressItem(
                      label: 'Remaining',
                      value: '${goal.remainingHours.toStringAsFixed(1)}h',
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Progress bar
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: ThemeConstants.muted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: goal.progressPercentage,
              child: Container(
                decoration: BoxDecoration(
                  color: _getGoalPriorityColor(goal.priority),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressItem({
    required String label,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
        ),
        Text(
          value,
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeConstants.foreground.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.info,
                color: ThemeConstants.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Goal Details',
                style: ThemeConstants.titleLarge.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          _buildInfoRow(
            icon: LucideIcons.calendar,
            label: 'Timeframe',
            value: goal.timeframe.displayName,
          ),
          
          _buildInfoRow(
            icon: LucideIcons.tag,
            label: 'Category',
            value: goal.category,
          ),
          
          if (goal.deadline != null)
            _buildInfoRow(
              icon: LucideIcons.clock,
              label: 'Deadline',
              value: '${goal.deadline!.day}/${goal.deadline!.month}/${goal.deadline!.year}',
              valueColor: goal.isDeadlineApproaching || goal.isOverdue
                ? ThemeConstants.destructive
                : null,
            ),
          
          _buildInfoRow(
            icon: LucideIcons.calendar,
            label: 'Created',
            value: '${goal.createdAt.day}/${goal.createdAt.month}/${goal.createdAt.year}',
          ),
          
          if (goal.isCompleted)
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.checkCircle,
                    color: Colors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Goal Completed!',
                    style: ThemeConstants.titleMedium.copyWith(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: ThemeConstants.mutedForeground,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: ThemeConstants.bodyMedium.copyWith(
                color: ThemeConstants.mutedForeground,
              ),
            ),
          ),
          Text(
            value,
            style: ThemeConstants.bodyMedium.copyWith(
              color: valueColor ?? ThemeConstants.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSessionsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeConstants.foreground.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.clock,
                color: ThemeConstants.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Recent Sessions',
                style: ThemeConstants.titleLarge.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Placeholder for future implementation
          Center(
            child: Column(
              children: [
                Icon(
                  LucideIcons.clock,
                  size: 48,
                  color: ThemeConstants.mutedForeground.withOpacity(0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Session history coming soon!',
                  style: ThemeConstants.bodyMedium.copyWith(
                    color: ThemeConstants.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getGoalPriorityColor(GoalPriority priority) {
    switch (priority) {
      case GoalPriority.high:
        return ThemeConstants.primary;
      case GoalPriority.medium:
        return const Color(0xFFd97757);
      case GoalPriority.low:
        return ThemeConstants.mutedForeground;
    }
  }

  void _navigateToEdit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CreateGoalScreen(goalToEdit: goal),
      ),
    );
  }
}