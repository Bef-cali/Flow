import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/session_model.dart';
import '../models/goal_model.dart';
import '../constants/app_constants.dart';
import 'local_goal_service.dart';
import 'streak_service.dart';

class TimerService {
  static final TimerService _instance = TimerService._internal();
  factory TimerService() => _instance;
  TimerService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final LocalGoalService _localGoalService = LocalGoalService();

  // Timer state
  SessionModel? _currentSession;
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _isRunning = false;

  // Stream controllers for state updates
  final StreamController<SessionModel?> _currentSessionController =
      StreamController<SessionModel?>.broadcast();
  final StreamController<int> _timerController =
      StreamController<int>.broadcast();
  final StreamController<bool> _isRunningController =
      StreamController<bool>.broadcast();

  // Getters
  SessionModel? get currentSession => _currentSession;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isRunning => _isRunning;

  // Streams
  Stream<SessionModel?> get currentSessionStream => _currentSessionController.stream;
  Stream<int> get timerStream => _timerController.stream;
  Stream<bool> get isRunningStream => _isRunningController.stream;

  // Maximum session duration (12 hours in seconds)
  static const int maxSessionDurationSeconds = 12 * 60 * 60;

  // Start a new session
  Future<SessionModel> startSession({
    String? goalId,
    String category = 'general',
    String? sessionNotes,
  }) async {
    try {
      // Stop any existing session
      if (_currentSession != null) {
        await stopSession();
      }

      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Check daily limit (prevent abuse)
      final todaysSessions = await getTodaysSessions();
      final todaysTotal = todaysSessions.fold<int>(
        0, 
        (sum, session) => sum + session.actualDurationMinutes,
      );

      if (todaysTotal >= (12 * 60)) { // 12 hours limit
        throw Exception('Daily time limit reached (12 hours)');
      }

      // Create session request
      final request = CreateSessionRequest(
        goalId: goalId,
        category: category,
        sessionNotes: sessionNotes,
      );

      // Insert into database (without goal_id since it's stored locally)
      final sessionData = request.toJson();
      sessionData.remove('goal_id'); // Remove goal_id from database insert
      
      final response = await _supabase
          .from('manual_sessions')
          .insert({
            ...sessionData,
            'user_id': user.id,
          })
          .select()
          .single();

      _currentSession = SessionModel.fromJson(response);
      _elapsedSeconds = 0;
      
      // Link session to goal locally if goalId is provided
      if (goalId != null) {
        await _localGoalService.linkSessionToGoal(
          _currentSession!.id,
          goalId,
          startTime: _currentSession!.startTime,
          durationMinutes: 0, // Session just started
          notes: sessionNotes,
          category: category,
        );
      }
      
      // Store session in secure storage for recovery
      await _storeCurrentSession();
      
      // Start timer
      await _startTimer();

      _currentSessionController.add(_currentSession);
      return _currentSession!;

    } catch (e) {
      throw Exception('Failed to start session: ${e.toString()}');
    }
  }

  // Stop current session
  Future<SessionModel?> stopSession({String? notes}) async {
    try {
      if (_currentSession == null) return null;

      _stopTimer();

      // Calculate final duration
      final durationMinutes = (_elapsedSeconds / 60).round();
      
      // Update session in database
      final updateRequest = UpdateSessionRequest(
        endTime: DateTime.now(),
        durationMinutes: durationMinutes,
        isActive: false,
        sessionNotes: notes ?? _currentSession!.sessionNotes,
      );

      final response = await _supabase
          .from('manual_sessions')
          .update(updateRequest.toJson())
          .eq('id', _currentSession!.id)
          .select()
          .single();

      final completedSession = SessionModel.fromJson(response);

      // Update local goal session link with final duration
      try {
        final localSessionsBox = await _localGoalService.sessionsBox;
        final localSession = localSessionsBox.get(_currentSession!.id);
        if (localSession != null) {
          final updatedLocalSession = localSession.copyWith(
            endTime: completedSession.endTime,
            durationMinutes: durationMinutes,
            notes: notes,
          );
          await localSessionsBox.put(_currentSession!.id, updatedLocalSession);
        }
      } catch (e) {
        // Silent failure for local session update
      }

      // Update daily stats
      await _updateDailyStats(completedSession);

      // Clear current session
      _currentSession = null;
      _elapsedSeconds = 0;
      await _clearStoredSession();

      _currentSessionController.add(null);
      _timerController.add(0);

      return completedSession;

    } catch (e) {
      throw Exception('Failed to stop session: ${e.toString()}');
    }
  }

  // Pause current session
  Future<void> pauseSession() async {
    if (_currentSession == null || !_isRunning) return;

    try {
      _stopTimer();

      // Update session as paused (not active, but no end time)
      await _supabase
          .from('manual_sessions')
          .update({
            'is_active': false,
            'duration_minutes': (_elapsedSeconds / 60).round(),
          })
          .eq('id', _currentSession!.id);

      _currentSession = _currentSession!.copyWith(isActive: false);
      await _storeCurrentSession();

      _currentSessionController.add(_currentSession);

    } catch (e) {
      throw Exception('Failed to pause session: ${e.toString()}');
    }
  }

  // Resume paused session
  Future<void> resumeSession() async {
    if (_currentSession == null || _isRunning) return;

    try {
      // Update session as active
      await _supabase
          .from('manual_sessions')
          .update({'is_active': true})
          .eq('id', _currentSession!.id);

      _currentSession = _currentSession!.copyWith(isActive: true);
      await _storeCurrentSession();
      await _startTimer();

      _currentSessionController.add(_currentSession);

    } catch (e) {
      throw Exception('Failed to resume session: ${e.toString()}');
    }
  }

  // Get today's sessions
  Future<List<SessionModel>> getTodaysSessions() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final response = await _supabase
          .from('manual_sessions')
          .select()
          .eq('user_id', user.id)
          .gte('start_time', startOfDay.toIso8601String())
          .lt('start_time', endOfDay.toIso8601String())
          .order('start_time', ascending: false);

      return response
          .map<SessionModel>((json) => SessionModel.fromJson(json))
          .toList();

    } catch (e) {
      throw Exception('Failed to get today\'s sessions: ${e.toString()}');
    }
  }

  // Get session history with pagination
  Future<List<SessionModel>> getSessionHistory({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('manual_sessions')
          .select()
          .eq('user_id', user.id)
          .eq('is_active', false)
          .order('start_time', ascending: false)
          .range(offset, offset + limit - 1);

      return response
          .map<SessionModel>((json) => SessionModel.fromJson(json))
          .toList();

    } catch (e) {
      throw Exception('Failed to get session history: ${e.toString()}');
    }
  }

  // Get sessions for a specific goal (from local storage)
  Future<List<SessionModel>> getGoalSessions(String goalId) async {
    try {
      final localSessions = await _localGoalService.getGoalSessions(goalId);
      
      // Convert local sessions to SessionModel format
      // Note: This returns local session data only, not linked to database sessions
      return localSessions.map((localSession) => SessionModel(
        id: localSession.sessionId,
        userId: 'local_user',
        goalId: localSession.goalId,
        startTime: localSession.startTime,
        endTime: localSession.endTime,
        durationMinutes: localSession.durationMinutes,
        isActive: false,
        sessionNotes: localSession.notes,
        category: localSession.category,
        createdAt: localSession.startTime,
      )).toList();

    } catch (e) {
      throw Exception('Failed to get goal sessions: ${e.toString()}');
    }
  }

  // Get session statistics
  Future<SessionStats> getSessionStats() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('manual_sessions')
          .select('duration_minutes, start_time')
          .eq('user_id', user.id)
          .eq('is_active', false)
          .not('duration_minutes', 'is', null);

      if (response.isEmpty) {
        return const SessionStats(
          totalSessions: 0,
          totalHours: 0.0,
          averageSessionHours: 0.0,
          longestSessionMinutes: 0,
        );
      }

      final sessions = response.cast<Map<String, dynamic>>();
      final totalSessions = sessions.length;
      final totalMinutes = sessions.fold<int>(
        0, 
        (sum, session) => sum + (session['duration_minutes'] as int? ?? 0),
      );
      final longestSession = sessions.fold<int>(
        0,
        (max, session) {
          final duration = session['duration_minutes'] as int? ?? 0;
          return duration > max ? duration : max;
        },
      );

      final totalHours = totalMinutes / 60.0;
      final averageHours = totalHours / totalSessions;

      // Get last session date
      DateTime? lastSessionDate;
      if (sessions.isNotEmpty) {
        final lastSession = sessions.first;
        lastSessionDate = DateTime.parse(lastSession['start_time'] as String);
      }

      return SessionStats(
        totalSessions: totalSessions,
        totalHours: totalHours,
        averageSessionHours: averageHours,
        longestSessionMinutes: longestSession,
        lastSessionDate: lastSessionDate,
      );

    } catch (e) {
      throw Exception('Failed to get session stats: ${e.toString()}');
    }
  }

  // Private methods
  Future<void> _startTimer() async {
    _isRunning = true;
    _isRunningController.add(true);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
      _timerController.add(_elapsedSeconds);

      // Auto-stop at maximum duration
      if (_elapsedSeconds >= maxSessionDurationSeconds) {
        stopSession();
      }

      // Periodically update stored session (every minute)
      if (_elapsedSeconds % 60 == 0) {
        _storeCurrentSession();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _isRunningController.add(false);
  }

  Future<void> _storeCurrentSession() async {
    if (_currentSession == null) return;

    final sessionData = {
      'session': _currentSession!.toJson(),
      'elapsedSeconds': _elapsedSeconds,
    };

    await _secureStorage.write(
      key: AppConstants.currentSessionKey,
      value: sessionData.toString(),
    );
  }

  Future<void> _clearStoredSession() async {
    await _secureStorage.delete(key: AppConstants.currentSessionKey);
  }

  // Recovery method for app restart
  Future<void> recoverSession() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // Look for active session in database
      final response = await _supabase
          .from('manual_sessions')
          .select()
          .eq('user_id', user.id)
          .eq('is_active', true)
          .maybeSingle();

      if (response != null) {
        _currentSession = SessionModel.fromJson(response);
        
        // Calculate elapsed time since start
        final now = DateTime.now();
        final elapsed = now.difference(_currentSession!.startTime);
        _elapsedSeconds = elapsed.inSeconds;

        // Check if session is still valid (not over 12 hours)
        if (_elapsedSeconds >= maxSessionDurationSeconds) {
          await stopSession();
          return;
        }

        await _startTimer();
        _currentSessionController.add(_currentSession);
      }

    } catch (e) {
      // Silent failure for recovery
    }
  }

  Future<void> _updateDailyStats(SessionModel session) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final sessionDate = session.startTime;
      final dateOnly = DateTime(sessionDate.year, sessionDate.month, sessionDate.day);

      // Check if daily stat exists
      final existingStat = await _supabase
          .from('daily_stats')
          .select('*')
          .eq('user_id', user.id)
          .eq('date', dateOnly.toIso8601String().split('T')[0])
          .eq('source', 'manual')
          .maybeSingle();

      final minutes = session.actualDurationMinutes;

      if (existingStat != null) {
        // Update existing stat
        await _supabase
            .from('daily_stats')
            .update({
              'minutes_coded': existingStat['minutes_coded'] + minutes,
            })
            .eq('id', existingStat['id']);
      } else {
        // Create new stat
        await _supabase.from('daily_stats').insert({
          'user_id': user.id,
          'date': dateOnly.toIso8601String().split('T')[0],
          'minutes_coded': minutes,
          'source': 'manual',
        });
      }

      // Trigger streak calculation after successful daily stats update
      try {
        final streakService = StreakService();
        await streakService.calculateAndUpdateStreak();
      } catch (streakError) {
        // Log streak error but don't fail the session completion
        if (kDebugMode) {
          print('Warning: Failed to update streak after session: $streakError');
        }
      }

    } catch (e) {
      // Silent failure for stats update
    }
  }

  // Cleanup
  void dispose() {
    _timer?.cancel();
    _currentSessionController.close();
    _timerController.close();
    _isRunningController.close();
  }
}