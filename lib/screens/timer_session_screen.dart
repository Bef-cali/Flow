import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/timer_provider.dart';
import '../models/goal_model.dart';
import '../constants/theme_constants.dart';

class TimerSessionScreen extends StatefulWidget {
  const TimerSessionScreen({super.key});

  @override
  State<TimerSessionScreen> createState() => _TimerSessionScreenState();
}

class _TimerSessionScreenState extends State<TimerSessionScreen> 
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final TextEditingController _notesController = TextEditingController();
  bool _showNotes = false;

  @override
  void initState() {
    super.initState();
    
    // Hide system UI for immersive experience
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
      overlays: [],
    );
    
    // Setup pulse animation
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    // Start pulse animation if timer is running
    final timerProvider = Provider.of<TimerProvider>(context, listen: false);
    if (timerProvider.isRunning) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    
    _pulseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TimerProvider>(
      builder: (context, timerProvider, child) {
        // Update pulse animation based on timer state
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (timerProvider.isRunning && !_pulseController.isAnimating) {
            _pulseController.repeat(reverse: true);
          } else if (!timerProvider.isRunning && _pulseController.isAnimating) {
            _pulseController.stop();
            _pulseController.reset();
          }
        });

        return Scaffold(
          backgroundColor: _getBackgroundColor(timerProvider),
          body: SafeArea(
            child: Stack(
              children: [
                // Background pattern
                _buildBackgroundPattern(),
                
                // Main content
                Column(
                  children: [
                    // Header with back button and goal info
                    _buildHeader(timerProvider),
                    
                    // Main timer area
                    Expanded(
                      child: _buildTimerArea(timerProvider),
                    ),
                    
                    // Controls section
                    _buildControls(timerProvider),
                  ],
                ),
                
                // Floating notes section
                if (_showNotes) _buildNotesOverlay(timerProvider),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBackgroundPattern() {
    return Positioned.fill(
      child: CustomPaint(
        painter: BackgroundPatternPainter(),
      ),
    );
  }

  Widget _buildHeader(TimerProvider timerProvider) {
    final session = timerProvider.currentSession;
    final hasGoal = session?.goal != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // Back button
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                LucideIcons.chevronLeft,
                color: Colors.white,
                size: 20,
              ),
              padding: EdgeInsets.zero,
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Session info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _getStatusColor(timerProvider),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getStatusText(timerProvider.state),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                
                if (hasGoal) ...[
                  const SizedBox(height: 4),
                  Text(
                    session!.goal!.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          
          // Notes button
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(_showNotes ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              onPressed: () => setState(() => _showNotes = !_showNotes),
              icon: Icon(
                LucideIcons.fileText,
                color: Colors.white,
                size: 20,
              ),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerArea(TimerProvider timerProvider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Main timer circle
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: timerProvider.isRunning ? _pulseAnimation.value : 1.0,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Progress ring (for goal progress)
                      if (timerProvider.currentSession?.goal != null)
                        Positioned.fill(
                          child: CircularProgressIndicator(
                            value: timerProvider.goalProgress,
                            strokeWidth: 4,
                            backgroundColor: Colors.transparent,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      
                      // Timer display
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Main time
                            Text(
                              timerProvider.formattedHours,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -2,
                                fontFamily: 'Belanosima',
                              ),
                            ),
                            
                            const SizedBox(height: 8),
                            
                            // Session duration text
                            Text(
                              'Session Duration',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1,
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
          
          const SizedBox(height: 48),
          
          // Goal progress (if applicable)
          if (timerProvider.currentSession?.goal != null)
            _buildGoalProgress(timerProvider.currentSession!.goal!),
          
          const SizedBox(height: 24),
          
          // Daily progress
          FutureBuilder<String>(
            future: timerProvider.getTodaysTotalTime(),
            builder: (context, snapshot) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.calendar,
                      color: Colors.white.withOpacity(0.8),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Today: ${snapshot.data ?? '0m'}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildGoalProgress(GoalModel goal) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      margin: const EdgeInsets.symmetric(horizontal: 40),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.target,
                color: Colors.white.withOpacity(0.8),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Goal Progress',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Text(
                '${(goal.progressPercentage * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Progress bar
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: goal.progressPercentage,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            goal.progressDisplayText,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildControls(TimerProvider timerProvider) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Stop button
          _buildControlButton(
            onPressed: timerProvider.isStopping ? null : () => _showStopConfirmation(timerProvider),
            icon: LucideIcons.square,
            label: 'Stop',
            color: Colors.red.withOpacity(0.8),
            isLoading: timerProvider.isStopping,
          ),
          
          // Main play/pause button
          _buildMainControlButton(
            onPressed: timerProvider.isLoading ? null : () => timerProvider.toggleTimer(),
            icon: _getMainButtonIcon(timerProvider),
            isLoading: timerProvider.isLoading,
          ),
          
          // Break button (placeholder for future Pomodoro)
          _buildControlButton(
            onPressed: () => _showBreakDialog(),
            icon: LucideIcons.coffee,
            label: 'Break',
            color: Colors.orange.withOpacity(0.8),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color color,
    bool isLoading = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: color.withOpacity(0.5),
              width: 2,
            ),
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: isLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  )
                : Icon(icon, color: color, size: 24),
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildMainControlButton({
    required VoidCallback? onPressed,
    required IconData icon,
    bool isLoading = false,
  }) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: isLoading
            ? SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getBackgroundColor(Provider.of<TimerProvider>(context, listen: false)),
                  ),
                ),
              )
            : Icon(
                icon, 
                color: _getBackgroundColor(Provider.of<TimerProvider>(context, listen: false)),
                size: 32,
              ),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildNotesOverlay(TimerProvider timerProvider) {
    return Positioned(
      top: 100,
      left: 20,
      right: 20,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.fileText, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Session Notes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => setState(() => _showNotes = false),
                  icon: const Icon(LucideIcons.x, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                hintText: 'Add notes about this session...',
                border: OutlineInputBorder(),
                filled: true,
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // TODO: Save notes to session
                  setState(() => _showNotes = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Notes saved!')),
                  );
                },
                child: const Text('Save Notes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods
  Color _getBackgroundColor(TimerProvider timerProvider) {
    final session = timerProvider.currentSession;
    if (session?.goal != null) {
      return _getGoalPriorityColor(session!.goal!.priority);
    }
    return ThemeConstants.primary;
  }

  Color _getGoalPriorityColor(GoalPriority priority) {
    switch (priority) {
      case GoalPriority.high:
        return ThemeConstants.primary;
      case GoalPriority.medium:
        return const Color(0xFFd97757);
      case GoalPriority.low:
        return const Color(0xFF8B7355);
    }
  }

  Color _getStatusColor(TimerProvider timerProvider) {
    if (timerProvider.isRunning) return Colors.green;
    if (timerProvider.isPaused) return Colors.orange;
    return Colors.grey;
  }

  String _getStatusText(TimerState state) {
    switch (state) {
      case TimerState.running:
        return 'IN PROGRESS';
      case TimerState.paused:
        return 'PAUSED';
      case TimerState.stopping:
        return 'STOPPING...';
      default:
        return 'READY';
    }
  }

  IconData _getMainButtonIcon(TimerProvider timerProvider) {
    if (timerProvider.isRunning) return LucideIcons.pause;
    if (timerProvider.isPaused) return LucideIcons.play;
    return LucideIcons.play;
  }

  void _showStopConfirmation(TimerProvider timerProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop Session'),
        content: Text(
          'Are you sure you want to stop this session?\n\nTime tracked: ${timerProvider.formattedTime}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continue'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final notes = _notesController.text.trim();
              await timerProvider.stopSession(notes: notes.isEmpty ? null : notes);
              if (mounted) {
                Navigator.of(context).pop(); // Exit focus mode
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Stop Session'),
          ),
        ],
      ),
    );
  }

  void _showBreakDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Take a Break'),
        content: const Text('Pomodoro break feature coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// Custom painter for background pattern
class BackgroundPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1;

    // Draw subtle grid pattern
    const spacing = 40.0;
    for (double i = 0; i < size.width; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += spacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}