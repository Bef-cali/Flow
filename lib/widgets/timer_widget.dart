import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/timer_provider.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';
import '../screens/timer_session_screen.dart';
import 'goal_selector_dialog.dart';

class TimerWidget extends StatelessWidget {
  const TimerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TimerProvider>(
      builder: (context, timerProvider, child) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ThemeConstants.background,
                ThemeConstants.background.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(ThemeConstants.radiusXl),
            border: Border.all(
              color: ThemeConstants.border.withOpacity(0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: ThemeConstants.foreground.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Header with session info
                  _buildHeader(context, timerProvider),
                  
                  const SizedBox(height: 24),
                  
                  // Main timer circle
                  _buildTimerCircle(context, timerProvider),
                  
                  const SizedBox(height: 32),
                  
                  // Control buttons
                  _buildControlButtons(context, timerProvider),
                  
                  const SizedBox(height: 16),
                  
                  // Session info footer
                  _buildSessionInfo(context, timerProvider),
                ],
              ),
              
              // Expansion arrow button
              Positioned(
                top: 0,
                right: 0,
                child: _buildExpansionButton(context, timerProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, TimerProvider timerProvider) {
    if (!timerProvider.hasActiveSession) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            LucideIcons.timer,
            color: ThemeConstants.mutedForeground,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            'Ready to Focus',
            style: ThemeConstants.titleMedium.copyWith(
              color: ThemeConstants.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    final session = timerProvider.currentSession!;
    final hasGoal = session.goal != null;

    return Column(
      children: [
        // Status indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: timerProvider.isRunning 
                  ? Colors.green 
                  : timerProvider.isPaused 
                    ? Colors.orange
                    : ThemeConstants.mutedForeground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _getStatusText(timerProvider.state),
              style: ThemeConstants.bodySmall.copyWith(
                color: ThemeConstants.mutedForeground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        
        if (hasGoal) ...[
          const SizedBox(height: 12),
          // Goal info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getGoalPriorityColor(session.goal!.priority).withOpacity(0.1),
              borderRadius: BorderRadius.circular(ThemeConstants.radiusSm),
              border: Border.all(
                color: _getGoalPriorityColor(session.goal!.priority).withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.target,
                  size: 14,
                  color: _getGoalPriorityColor(session.goal!.priority),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    session.goal!.title,
                    style: ThemeConstants.bodySmall.copyWith(
                      color: _getGoalPriorityColor(session.goal!.priority),
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTimerCircle(BuildContext context, TimerProvider timerProvider) {
    final size = 200.0;
    final strokeWidth = 8.0;
    
    // Calculate progress for goal (if any)
    final progress = timerProvider.hasActiveSession && timerProvider.currentSession!.goal != null
        ? timerProvider.goalProgress
        : 0.0;

    return GestureDetector(
      onTap: () => _showTimerSessionScreen(context, timerProvider),
      child: Container(
        width: size,
        height: size,
        child: Stack(
          children: [
            // Background circle
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: ThemeConstants.border.withOpacity(0.3),
                  width: strokeWidth,
                ),
              ),
            ),
            
            // Progress circle (for goal progress)
            if (timerProvider.hasActiveSession && progress > 0)
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: strokeWidth,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getGoalPriorityColor(timerProvider.currentSession!.goal!.priority),
                  ),
                ),
              ),
            
            // Timer display
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Main time display
                  Text(
                    timerProvider.formattedTime,
                    style: ThemeConstants.headlineLarge.copyWith(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: ThemeConstants.foreground,
                      letterSpacing: -1,
                    ),
                  ),
                  
                  // Small duration hint
                  if (timerProvider.elapsedSeconds > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${(timerProvider.elapsedSeconds / 60).floor()} minutes',
                      style: ThemeConstants.bodySmall.copyWith(
                        color: ThemeConstants.mutedForeground,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            // Pulse animation for running state
            if (timerProvider.isRunning)
              Positioned.fill(
                child: AnimatedContainer(
                  duration: const Duration(seconds: 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: ThemeConstants.primary.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButtons(BuildContext context, TimerProvider timerProvider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Stop button (only when session is active)
        if (timerProvider.hasActiveSession) ...[
          _buildActionButton(
            onPressed: timerProvider.isStopping ? null : () => _stopSession(context, timerProvider),
            icon: LucideIcons.square,
            label: 'Stop',
            color: ThemeConstants.destructive,
            isLoading: timerProvider.isStopping,
          ),
          const SizedBox(width: 16),
        ],
        
        // Main play/pause button
        _buildMainButton(
          onPressed: timerProvider.isLoading ? null : () => _toggleTimer(context, timerProvider),
          icon: _getMainButtonIcon(timerProvider),
          isLoading: timerProvider.isLoading,
        ),
        
        // Goal selection button (only when not active)
        if (!timerProvider.hasActiveSession) ...[
          const SizedBox(width: 16),
          _buildActionButton(
            onPressed: () => _showGoalSelector(context),
            icon: LucideIcons.target,
            label: 'Goal',
            color: ThemeConstants.primary,
          ),
        ],
      ],
    );
  }

  Widget _buildMainButton({
    required VoidCallback? onPressed,
    required IconData icon,
    bool isLoading = false,
  }) {
    return SizedBox(
      width: 80,
      height: 80,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemeConstants.primary,
          foregroundColor: ThemeConstants.primaryForeground,
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
          elevation: isLoading ? 0 : 4,
          shadowColor: ThemeConstants.primary.withOpacity(0.4),
        ),
        child: isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    ThemeConstants.primaryForeground,
                  ),
                ),
              )
            : Icon(icon, size: 32),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color color,
    bool isLoading = false,
  }) {
    return Column(
      children: [
        SizedBox(
          width: 56,
          height: 56,
          child: OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color.withOpacity(0.3)),
              shape: const CircleBorder(),
              padding: EdgeInsets.zero,
            ),
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  )
                : Icon(icon, size: 20),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: ThemeConstants.bodySmall.copyWith(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSessionInfo(BuildContext context, TimerProvider timerProvider) {
    return FutureBuilder<String>(
      future: timerProvider.getTodaysTotalTime(),
      builder: (context, snapshot) {
        final todaysTotal = snapshot.data ?? '0m';
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: ThemeConstants.muted.withOpacity(0.3),
            borderRadius: BorderRadius.circular(ThemeConstants.radiusLg),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoItem(
                icon: LucideIcons.calendar,
                label: 'Today',
                value: todaysTotal,
              ),
              Container(
                width: 1,
                height: 20,
                color: ThemeConstants.border,
              ),
              _buildInfoItem(
                icon: LucideIcons.clock,
                label: 'Session',
                value: timerProvider.formattedTime,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: ThemeConstants.mutedForeground,
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: ThemeConstants.bodySmall.copyWith(
                color: ThemeConstants.mutedForeground,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: ThemeConstants.titleSmall.copyWith(
                color: ThemeConstants.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Helper methods
  String _getStatusText(TimerState state) {
    switch (state) {
      case TimerState.idle:
        return 'Ready to start';
      case TimerState.running:
        return 'In progress';
      case TimerState.paused:
        return 'Paused';
      case TimerState.stopping:
        return 'Stopping...';
    }
  }

  IconData _getMainButtonIcon(TimerProvider timerProvider) {
    switch (timerProvider.state) {
      case TimerState.idle:
        return LucideIcons.play;
      case TimerState.running:
        return LucideIcons.pause;
      case TimerState.paused:
        return LucideIcons.play;
      case TimerState.stopping:
        return LucideIcons.square;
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

  // Action methods
  Future<void> _toggleTimer(BuildContext context, TimerProvider timerProvider) async {
    if (timerProvider.isIdle) {
      // Show goal selection first, then start
      await _showGoalSelector(context, autoStart: true);
    } else {
      await timerProvider.toggleTimer();
    }
  }

  Future<void> _stopSession(BuildContext context, TimerProvider timerProvider) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop Session'),
        content: const Text('Are you sure you want to stop the current session? This will save your progress.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Stop Session'),
          ),
        ],
      ),
    );

    if (result == true) {
      await timerProvider.stopSession();
    }
  }

  Future<void> _showGoalSelector(BuildContext context, {bool autoStart = false}) async {
    final selectedGoal = await showDialog<GoalModel?>(
      context: context,
      builder: (context) => GoalSelectorDialog(autoStart: autoStart),
    );

    if (selectedGoal != null && autoStart) {
      final timerProvider = Provider.of<TimerProvider>(context, listen: false);
      await timerProvider.startSession(
        goalId: selectedGoal.id,
        category: selectedGoal.category,
      );
    }
  }

  Widget _buildExpansionButton(BuildContext context, TimerProvider timerProvider) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showTimerSessionScreen(context, timerProvider),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: ThemeConstants.mutedForeground.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: ThemeConstants.border.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Icon(
            LucideIcons.maximize2,
            size: 16,
            color: ThemeConstants.mutedForeground,
          ),
        ),
      ),
    );
  }

  void _showTimerSessionScreen(BuildContext context, TimerProvider timerProvider) {
    // Allow expansion in both active and idle states
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const TimerSessionScreen(),
      ),
    );
  }
}