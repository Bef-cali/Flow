import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/session_model.dart';
import '../models/goal_model.dart';
import 'timer_service.dart';
import 'streak_provider.dart';
import 'notification_service.dart';

enum TimerState {
  idle,
  running,
  paused,
  stopping,
}

class TimerProvider extends ChangeNotifier {
  final TimerService _timerService = TimerService();
  final NotificationService _notificationService = NotificationService();
  StreakProvider? _streakProvider;

  // State variables
  TimerState _state = TimerState.idle;
  SessionModel? _currentSession;
  int _elapsedSeconds = 0;
  String? _errorMessage;
  bool _isLoading = false;

  // Stream subscriptions
  StreamSubscription<SessionModel?>? _sessionSubscription;
  StreamSubscription<int>? _timerSubscription;
  StreamSubscription<bool>? _runningSubscription;

  // Getters
  TimerState get state => _state;
  SessionModel? get currentSession => _currentSession;
  int get elapsedSeconds => _elapsedSeconds;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  
  // Convenience getters
  bool get isIdle => _state == TimerState.idle;
  bool get isRunning => _state == TimerState.running;
  bool get isPaused => _state == TimerState.paused;
  bool get isStopping => _state == TimerState.stopping;
  bool get hasActiveSession => _currentSession != null;
  
  // Formatted time getters
  String get formattedTime {
    final minutes = _elapsedSeconds ~/ 60;
    final seconds = _elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedHours {
    final hours = _elapsedSeconds ~/ 3600;
    final minutes = (_elapsedSeconds % 3600) ~/ 60;
    final seconds = _elapsedSeconds % 60;
    
    if (hours > 0) {
      return '${hours}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  // Progress percentage for current goal (if any)
  double get goalProgress {
    if (_currentSession?.goal == null) return 0.0;
    return _currentSession!.goal!.progressPercentage;
  }

  TimerProvider() {
    _initializeProvider();
  }

  /// Set the streak provider for notifications when sessions complete
  void setStreakProvider(StreakProvider streakProvider) {
    _streakProvider = streakProvider;
  }

  Future<void> _initializeProvider() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Initialize notification service
      await _notificationService.initialize();

      // Subscribe to timer service streams
      _sessionSubscription = _timerService.currentSessionStream.listen(
        _handleSessionChange,
        onError: _handleError,
      );

      _timerSubscription = _timerService.timerStream.listen(
        _handleTimerUpdate,
        onError: _handleError,
      );

      _runningSubscription = _timerService.isRunningStream.listen(
        _handleRunningStateChange,
        onError: _handleError,
      );

      // Attempt to recover any existing session
      await _timerService.recoverSession();

      // Initialize current state
      _currentSession = _timerService.currentSession;
      _elapsedSeconds = _timerService.elapsedSeconds;
      _updateState();

      _isLoading = false;
      notifyListeners();

    } catch (e) {
      _handleError(e);
    }
  }

  void _handleSessionChange(SessionModel? session) {
    _currentSession = session;
    _updateState();
    notifyListeners();
  }

  void _handleTimerUpdate(int seconds) {
    _elapsedSeconds = seconds;
    
    // Update notification with current elapsed time
    if (hasActiveSession && _notificationService.canShowNotifications) {
      _updateTimerNotification();
    }
    
    notifyListeners();
  }

  void _handleRunningStateChange(bool isRunning) {
    _updateState();
    
    // Update notification based on running state
    if (hasActiveSession && _notificationService.canShowNotifications) {
      _updateTimerNotification();
    }
    
    notifyListeners();
  }

  void _updateState() {
    if (_currentSession == null) {
      _state = TimerState.idle;
    } else if (_timerService.isRunning) {
      _state = TimerState.running;
    } else if (_currentSession!.isActive) {
      _state = TimerState.running;
    } else {
      _state = TimerState.paused;
    }
  }

  void _handleError(dynamic error) {
    _errorMessage = error.toString();
    _isLoading = false;
    notifyListeners();
  }

  // Start a new session
  Future<void> startSession({
    String? goalId,
    String category = 'general',
    String? sessionNotes,
  }) async {
    try {
      _clearError();
      _isLoading = true;
      notifyListeners();

      await _timerService.startSession(
        goalId: goalId,
        category: category,
        sessionNotes: sessionNotes,
      );

      // Show notification when timer starts
      if (_notificationService.canShowNotifications) {
        _updateTimerNotification();
      }

      _isLoading = false;
      notifyListeners();

    } catch (e) {
      _handleError(e);
    }
  }

  // Stop current session
  Future<SessionModel?> stopSession({String? notes}) async {
    try {
      _clearError();
      _state = TimerState.stopping;
      notifyListeners();

      final completedSession = await _timerService.stopSession(notes: notes);
      
      // Notify streak provider of session completion
      if (completedSession != null && _streakProvider != null) {
        final minutes = completedSession.actualDurationMinutes;
        if (minutes > 0) {
          if (kDebugMode) {
            print('TimerProvider: Notifying streak provider of completed session ($minutes minutes)');
          }
          
          // Don't await this to avoid blocking the UI
          _streakProvider!.onActivityCompleted(
            activityDate: completedSession.startTime,
            minutes: minutes,
          ).catchError((e) {
            if (kDebugMode) {
              print('TimerProvider: Error updating streak after session completion: $e');
            }
          });
        }
      }
      
      // Hide notification when timer stops
      if (_notificationService.canShowNotifications) {
        await _notificationService.hideTimerNotification();
      }
      
      _state = TimerState.idle;
      notifyListeners();

      return completedSession;

    } catch (e) {
      _handleError(e);
      _updateState();
      return null;
    }
  }

  // Pause current session
  Future<void> pauseSession() async {
    try {
      _clearError();
      await _timerService.pauseSession();
    } catch (e) {
      _handleError(e);
    }
  }

  // Resume paused session
  Future<void> resumeSession() async {
    try {
      _clearError();
      await _timerService.resumeSession();
    } catch (e) {
      _handleError(e);
    }
  }

  // Toggle timer (start/pause/resume)
  Future<void> toggleTimer({
    String? goalId,
    String category = 'general',
    String? sessionNotes,
  }) async {
    switch (_state) {
      case TimerState.idle:
        await startSession(
          goalId: goalId,
          category: category,
          sessionNotes: sessionNotes,
        );
        break;
      case TimerState.running:
        await pauseSession();
        break;
      case TimerState.paused:
        await resumeSession();
        break;
      case TimerState.stopping:
        // Do nothing while stopping
        break;
    }
  }

  // Get today's total time
  Future<String> getTodaysTotalTime() async {
    try {
      final sessions = await _timerService.getTodaysSessions();
      final totalMinutes = sessions.fold<int>(
        0,
        (sum, session) => sum + session.actualDurationMinutes,
      );
      
      // Add current session time if active
      final currentMinutes = hasActiveSession ? (_elapsedSeconds / 60).round() : 0;
      final grandTotal = totalMinutes + currentMinutes;
      
      final hours = grandTotal ~/ 60;
      final minutes = grandTotal % 60;
      
      if (hours > 0) {
        return '${hours}h ${minutes}m';
      }
      return '${minutes}m';

    } catch (e) {
      return '0m';
    }
  }

  // Get session statistics
  Future<SessionStats> getSessionStats() async {
    try {
      return await _timerService.getSessionStats();
    } catch (e) {
      return const SessionStats(
        totalSessions: 0,
        totalHours: 0.0,
        averageSessionHours: 0.0,
        longestSessionMinutes: 0,
      );
    }
  }

  // Get recent sessions
  Future<List<SessionModel>> getRecentSessions({int limit = 10}) async {
    try {
      return await _timerService.getSessionHistory(limit: limit);
    } catch (e) {
      return [];
    }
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

  // Check if max daily limit is approaching (warn at 10.5 hours)
  Future<bool> isDailyLimitApproaching() async {
    try {
      final totalToday = await getTodaysTotalTime();
      // Parse total time to minutes (simplified parsing)
      // This is a rough implementation - you might want to make it more robust
      return totalToday.contains('10h') || totalToday.contains('11h') || totalToday.contains('12h');
    } catch (e) {
      return false;
    }
  }

  // Session duration validation
  bool get isSessionTooLong {
    return _elapsedSeconds >= (11 * 60 * 60); // 11 hours warning
  }

  bool get hasReachedMaxDuration {
    return _elapsedSeconds >= TimerService.maxSessionDurationSeconds;
  }

  // Get time until max duration
  int get secondsUntilMaxDuration {
    return TimerService.maxSessionDurationSeconds - _elapsedSeconds;
  }

  String get timeUntilMaxDuration {
    final remaining = secondsUntilMaxDuration;
    if (remaining <= 0) return '0:00';
    
    final hours = remaining ~/ 3600;
    final minutes = (remaining % 3600) ~/ 60;
    return '${hours}:${minutes.toString().padLeft(2, '0')}';
  }

  /// Update timer notification with current elapsed time
  Future<void> _updateTimerNotification() async {
    if (!hasActiveSession || !_notificationService.canShowNotifications) {
      return;
    }

    try {
      final hours = _elapsedSeconds ~/ 3600;
      
      await _notificationService.showTimerNotification(
        elapsedTime: formattedTime,
        isPaused: isPaused,
        hoursElapsed: hours,
      );
    } catch (e) {
      if (kDebugMode) {
        print('TimerProvider: Failed to update timer notification: $e');
      }
    }
  }

  @override
  void dispose() {
    _sessionSubscription?.cancel();
    _timerSubscription?.cancel();
    _runningSubscription?.cancel();
    super.dispose();
  }
}