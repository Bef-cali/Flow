import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/goal_provider.dart';
import '../services/timer_provider.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';
import '../screens/create_goal_screen.dart';

class GoalSelectorDialog extends StatefulWidget {
  final bool autoStart;

  const GoalSelectorDialog({
    super.key,
    this.autoStart = false,
  });

  @override
  State<GoalSelectorDialog> createState() => _GoalSelectorDialogState();
}

class _GoalSelectorDialogState extends State<GoalSelectorDialog> {
  String _selectedOption = 'general'; // 'general', 'goal', 'new'
  GoalModel? _selectedGoal;
  bool _isStarting = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildOptions(),
            const SizedBox(height: 24),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: ThemeConstants.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
          ),
          child: const Icon(
            LucideIcons.timer,
            size: 28,
            color: ThemeConstants.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.autoStart ? 'Start Timer Session' : 'Select Focus Mode',
          style: ThemeConstants.headlineSmall.copyWith(
            color: ThemeConstants.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose how you want to track your time',
          style: ThemeConstants.bodyMedium.copyWith(
            color: ThemeConstants.mutedForeground,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildOptions() {
    return Column(
      children: [
        // General Session Option
        _buildOptionCard(
          value: 'general',
          title: 'General Session',
          subtitle: 'Track time without a specific goal',
          icon: LucideIcons.clock,
          isSelected: _selectedOption == 'general',
          onTap: () => _selectOption('general'),
        ),
        
        const SizedBox(height: 12),
        
        // Goal-based Session Option
        Consumer<GoalProvider>(
          builder: (context, goalProvider, child) {
            final availableGoals = goalProvider.goalsForTimer;
            
            return _buildOptionCard(
              value: 'goal',
              title: 'Goal-focused Session',
              subtitle: availableGoals.isEmpty 
                ? 'No active goals available'
                : 'Track time towards a specific goal',
              icon: LucideIcons.target,
              isSelected: _selectedOption == 'goal',
              onTap: availableGoals.isEmpty ? null : () => _selectOption('goal'),
              isDisabled: availableGoals.isEmpty,
              child: _selectedOption == 'goal' ? _buildGoalSelector() : null,
            );
          },
        ),
        
        const SizedBox(height: 12),
        
        // Create New Goal Option
        _buildOptionCard(
          value: 'new',
          title: 'Create New Goal',
          subtitle: 'Start a timer with a new goal',
          icon: LucideIcons.plus,
          isSelected: _selectedOption == 'new',
          onTap: () => _selectOption('new'),
        ),
      ],
    );
  }

  Widget _buildOptionCard({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback? onTap,
    bool isDisabled = false,
    Widget? child,
  }) {
    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
            ? ThemeConstants.primary.withOpacity(0.1)
            : ThemeConstants.background,
          border: Border.all(
            color: isSelected 
              ? ThemeConstants.primary
              : ThemeConstants.border.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected 
                      ? ThemeConstants.primary
                      : isDisabled
                        ? ThemeConstants.muted
                        : ThemeConstants.muted.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isSelected 
                      ? ThemeConstants.primaryForeground
                      : isDisabled
                        ? ThemeConstants.mutedForeground.withOpacity(0.5)
                        : ThemeConstants.mutedForeground,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: ThemeConstants.titleMedium.copyWith(
                          color: isDisabled 
                            ? ThemeConstants.mutedForeground.withOpacity(0.5)
                            : ThemeConstants.foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: ThemeConstants.bodySmall.copyWith(
                          color: isDisabled 
                            ? ThemeConstants.mutedForeground.withOpacity(0.5)
                            : ThemeConstants.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    LucideIcons.check,
                    size: 20,
                    color: ThemeConstants.primary,
                  ),
              ],
            ),
            if (child != null) ...[
              const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGoalSelector() {
    return Consumer<GoalProvider>(
      builder: (context, goalProvider, child) {
        final goals = goalProvider.goalsForTimer;
        
        return Container(
          constraints: const BoxConstraints(maxHeight: 200),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: goals.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final goal = goals[index];
              final isSelected = _selectedGoal?.id == goal.id;
              
              return GestureDetector(
                onTap: () => setState(() => _selectedGoal = goal),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected 
                      ? ThemeConstants.primary.withOpacity(0.1)
                      : ThemeConstants.background,
                    border: Border.all(
                      color: isSelected 
                        ? ThemeConstants.primary
                        : ThemeConstants.border.withOpacity(0.3),
                    ),
                    borderRadius: BorderRadius.circular(ThemeConstants.radiusMd),
                  ),
                  child: Row(
                    children: [
                      // Priority indicator
                      Container(
                        width: 4,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _getGoalPriorityColor(goal.priority),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Goal info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              goal.title,
                              style: ThemeConstants.bodyMedium.copyWith(
                                color: ThemeConstants.foreground,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              goal.progressDisplayText,
                              style: ThemeConstants.bodySmall.copyWith(
                                color: ThemeConstants.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Progress indicator
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: Stack(
                          children: [
                            CircularProgressIndicator(
                              value: goal.progressPercentage,
                              strokeWidth: 3,
                              backgroundColor: ThemeConstants.muted.withOpacity(0.3),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getGoalPriorityColor(goal.priority),
                              ),
                            ),
                            Center(
                              child: Text(
                                '${(goal.progressPercentage * 100).round()}%',
                                style: ThemeConstants.bodySmall.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: ThemeConstants.foreground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(null),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: ThemeConstants.border),
            ),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: _isStarting ? null : _handleAction,
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeConstants.primary,
              foregroundColor: ThemeConstants.primaryForeground,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isStarting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(widget.autoStart ? 'Start Timer' : 'Continue'),
          ),
        ),
      ],
    );
  }

  void _selectOption(String option) {
    setState(() {
      _selectedOption = option;
      if (option != 'goal') {
        _selectedGoal = null;
      }
    });
  }

  Future<void> _handleAction() async {
    switch (_selectedOption) {
      case 'general':
        if (widget.autoStart) {
          setState(() => _isStarting = true);
          final timerProvider = Provider.of<TimerProvider>(context, listen: false);
          await timerProvider.startSession(category: 'general');
        }
        Navigator.of(context).pop(null);
        break;
        
      case 'goal':
        if (_selectedGoal == null) return;
        
        if (widget.autoStart) {
          setState(() => _isStarting = true);
          final timerProvider = Provider.of<TimerProvider>(context, listen: false);
          await timerProvider.startSession(
            goalId: _selectedGoal!.id,
            category: _selectedGoal!.category,
          );
        }
        Navigator.of(context).pop(_selectedGoal);
        break;
        
      case 'new':
        Navigator.of(context).pop(null);
        // Navigate to goal creation screen
        _showCreateGoalScreen();
        break;
    }
  }

  Future<void> _showCreateGoalScreen() async {
    final result = await Navigator.of(context).push<GoalModel>(
      MaterialPageRoute(
        builder: (context) => const CreateGoalScreen(),
      ),
    );
    
    // If a goal was created and autoStart is enabled, start a timer with the new goal
    if (result != null && widget.autoStart) {
      setState(() => _isStarting = true);
      final timerProvider = Provider.of<TimerProvider>(context, listen: false);
      await timerProvider.startSession(
        goalId: result.id,
        category: result.category,
      );
    }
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
}