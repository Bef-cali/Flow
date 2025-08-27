import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';

class GoalCard extends StatelessWidget {
  final GoalModel goal;
  final VoidCallback? onTap;
  final VoidCallback? onToggleStatus;
  final VoidCallback? onDelete;
  final bool showActions;

  const GoalCard({
    super.key,
    required this.goal,
    this.onTap,
    this.onToggleStatus,
    this.onDelete,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeConstants.foreground.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with title and actions
              _buildHeader(context),
              
              const SizedBox(height: 12),
              
              // Description (if available)
              if (goal.description != null && goal.description!.isNotEmpty) ...[
                Text(
                  goal.description!,
                  style: ThemeConstants.bodyMedium.copyWith(
                    color: ThemeConstants.mutedForeground,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
              ],
              
              // Progress section
              _buildProgressSection(),
              
              const SizedBox(height: 16),
              
              // Footer with details
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        // Priority indicator
        Container(
          width: 4,
          height: 32,
          decoration: BoxDecoration(
            color: _getGoalPriorityColor(goal.priority),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        
        const SizedBox(width: 12),
        
        // Title and category
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.title,
                      style: ThemeConstants.titleMedium.copyWith(
                        color: ThemeConstants.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  
                  // Status badges
                  const SizedBox(width: 8),
                  if (goal.isCompleted)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.checkCircle,
                            size: 12,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Complete',
                            style: ThemeConstants.bodySmall.copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  if (goal.isOverdue)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: ThemeConstants.destructive.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.alertTriangle,
                            size: 12,
                            color: ThemeConstants.destructive,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Overdue',
                            style: ThemeConstants.bodySmall.copyWith(
                              color: ThemeConstants.destructive,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              
              const SizedBox(height: 4),
              
              // Category and priority
              Row(
                children: [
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
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _getGoalPriorityColor(goal.priority).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getPriorityIcon(goal.priority),
                          size: 10,
                          color: _getGoalPriorityColor(goal.priority),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          goal.priority.displayName.toUpperCase(),
                          style: ThemeConstants.bodySmall.copyWith(
                            color: _getGoalPriorityColor(goal.priority),
                            fontWeight: FontWeight.w600,
                            fontSize: 10,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // Action menu
        if (showActions)
          PopupMenuButton<String>(
            icon: Icon(
              LucideIcons.moreVertical,
              color: ThemeConstants.mutedForeground,
              size: 20,
            ),
            onSelected: (value) {
              switch (value) {
                case 'toggle':
                  onToggleStatus?.call();
                  break;
                case 'delete':
                  onDelete?.call();
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'toggle',
                child: Row(
                  children: [
                    Icon(
                      goal.isActive ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(goal.isActive ? 'Mark Inactive' : 'Mark Active'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.trash2,
                      size: 16,
                      color: ThemeConstants.destructive,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Delete',
                      style: TextStyle(color: ThemeConstants.destructive),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Progress bar
        Row(
          children: [
            Expanded(
              child: Container(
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
            ),
            const SizedBox(width: 12),
            Text(
              '${(goal.progressPercentage * 100).round()}%',
              style: ThemeConstants.titleSmall.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 8),
        
        // Progress text
        Text(
          goal.progressDisplayText,
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      children: [
        // Timeframe indicator
        Icon(
          _getTimeframeIcon(goal.timeframe),
          size: 16,
          color: ThemeConstants.mutedForeground,
        ),
        const SizedBox(width: 6),
        Text(
          goal.targetDisplayText,
          style: ThemeConstants.bodySmall.copyWith(
            color: ThemeConstants.mutedForeground,
            fontWeight: FontWeight.w500,
          ),
        ),
        
        const Spacer(),
        
        // Deadline (if exists)
        if (goal.deadline != null) ...[
          Icon(
            LucideIcons.calendar,
            size: 16,
            color: goal.isDeadlineApproaching || goal.isOverdue
                ? ThemeConstants.destructive
                : ThemeConstants.mutedForeground,
          ),
          const SizedBox(width: 4),
          Text(
            _getDeadlineText(),
            style: ThemeConstants.bodySmall.copyWith(
              color: goal.isDeadlineApproaching || goal.isOverdue
                  ? ThemeConstants.destructive
                  : ThemeConstants.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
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

  IconData _getPriorityIcon(GoalPriority priority) {
    switch (priority) {
      case GoalPriority.high:
        return LucideIcons.chevronUp;
      case GoalPriority.medium:
        return LucideIcons.minus;
      case GoalPriority.low:
        return LucideIcons.chevronDown;
    }
  }

  IconData _getTimeframeIcon(GoalTimeframe timeframe) {
    switch (timeframe) {
      case GoalTimeframe.daily:
        return LucideIcons.sun;
      case GoalTimeframe.weekly:
        return LucideIcons.calendar;
      case GoalTimeframe.total:
        return LucideIcons.target;
    }
  }

  String _getDeadlineText() {
    if (goal.deadline == null) return '';
    
    final days = goal.daysUntilDeadline;
    if (days == null) return '';
    
    if (days < 0) {
      return '${days.abs()} days overdue';
    } else if (days == 0) {
      return 'Due today';
    } else if (days == 1) {
      return 'Due tomorrow';
    } else {
      return 'Due in $days days';
    }
  }
}