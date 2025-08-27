import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/goal_provider.dart';
import '../constants/theme_constants.dart';

class GoalProgressSummary extends StatelessWidget {
  const GoalProgressSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GoalProvider>(
      builder: (context, goalProvider, child) {
        final summary = goalProvider.progressSummary;
        
        if (summary == null) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ThemeConstants.primary.withOpacity(0.1),
                ThemeConstants.primary.withOpacity(0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
            border: Border.all(
              color: ThemeConstants.primary.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: ThemeConstants.primary,
                      borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
                    ),
                    child: const Icon(
                      LucideIcons.trendingUp,
                      color: ThemeConstants.primaryForeground,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Progress Overview',
                          style: ThemeConstants.titleLarge.copyWith(
                            color: ThemeConstants.foreground,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Your goal achievements at a glance',
                          style: ThemeConstants.bodyMedium.copyWith(
                            color: ThemeConstants.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Stats grid
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: LucideIcons.target,
                      value: '${summary['totalGoals']}',
                      label: 'Total Goals',
                      color: ThemeConstants.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: LucideIcons.checkCircle,
                      value: '${summary['completedGoals']}',
                      label: 'Completed',
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: LucideIcons.clock,
                      value: '${(summary['completedHours'] as double).toStringAsFixed(1)}h',
                      label: 'Hours Logged',
                      color: const Color(0xFFd97757),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: LucideIcons.percent,
                      value: '${((summary['averageProgress'] as double) * 100).round()}%',
                      label: 'Avg Progress',
                      color: ThemeConstants.primary,
                    ),
                  ),
                ],
              ),
              
              // Alerts section (if any)
              if (summary['overdueGoals'] > 0 || summary['approachingDeadline'] > 0) ...[
                const SizedBox(height: 20),
                _buildAlertsSection(summary),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: color,
              ),
              const Spacer(),
              Text(
                value,
                style: ThemeConstants.headlineSmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: ThemeConstants.bodySmall.copyWith(
              color: ThemeConstants.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsSection(Map<String, dynamic> summary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThemeConstants.background,
        borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        border: Border.all(
          color: ThemeConstants.border.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.alertTriangle,
                size: 16,
                color: ThemeConstants.destructive,
              ),
              const SizedBox(width: 8),
              Text(
                'Attention Needed',
                style: ThemeConstants.titleMedium.copyWith(
                  color: ThemeConstants.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          if (summary['overdueGoals'] > 0)
            _buildAlertItem(
              icon: LucideIcons.clock,
              text: '${summary['overdueGoals']} overdue goals',
              color: ThemeConstants.destructive,
            ),
          
          if (summary['approachingDeadline'] > 0) ...[
            if (summary['overdueGoals'] > 0) const SizedBox(height: 8),
            _buildAlertItem(
              icon: LucideIcons.calendar,
              text: '${summary['approachingDeadline']} approaching deadlines',
              color: Colors.orange,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAlertItem({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          icon,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: ThemeConstants.bodySmall.copyWith(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}