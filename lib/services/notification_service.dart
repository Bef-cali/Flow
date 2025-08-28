import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _timerChannelId = 'timer_channel';
  static const String _timerChannelName = 'Timer Notifications';
  static const String _timerChannelDescription = 'Ongoing timer notifications with pause/stop controls';
  static const int _timerNotificationId = 1001;

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  bool _hasNotificationPermissions = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Android settings
      const AndroidInitializationSettings androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      // iOS settings
      const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        requestCriticalPermission: false,
      );

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
        onDidReceiveBackgroundNotificationResponse: _onNotificationTap,
      );

      // Create notification channel for Android
      if (Platform.isAndroid) {
        await _createNotificationChannel();
      }

      // Request permissions
      await _requestPermissions();

      _isInitialized = true;

      if (kDebugMode) {
        print('NotificationService: Initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Initialization failed: $e');
      }
    }
  }

  /// Create notification channel for Android
  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _timerChannelId,
      _timerChannelName,
      description: _timerChannelDescription,
      importance: Importance.low, // Low importance to prevent intrusive sounds
      playSound: false,
      enableVibration: false,
      showBadge: false,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        
        if (androidPlugin != null) {
          // Request both notification permissions and exact alarms permission for Android 13+
          final notificationGranted = await androidPlugin.requestNotificationsPermission();
          final exactAlarmGranted = await androidPlugin.requestExactAlarmsPermission();
          _hasNotificationPermissions = (notificationGranted ?? false) && (exactAlarmGranted ?? true);
        }
      } else if (Platform.isIOS) {
        final iosPlugin = _notifications.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        
        if (iosPlugin != null) {
          final granted = await iosPlugin.requestPermissions(
            alert: true,
            badge: true,
            sound: false, // Silent notifications for timer
          );
          _hasNotificationPermissions = granted ?? false;
        }
      }

      if (kDebugMode) {
        print('NotificationService: Permissions granted: $_hasNotificationPermissions');
      }
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Permission request failed: $e');
      }
      _hasNotificationPermissions = false;
    }
  }

  /// Handle notification tap actions
  @pragma('vm:entry-point')
  static void _onNotificationTap(NotificationResponse response) {
    if (kDebugMode) {
      print('NotificationService: Notification tapped - opening app');
    }
    // Simply open app when notification is tapped (no action buttons)
  }

  /// Show timer notification with current elapsed time
  Future<void> showTimerNotification({
    required String elapsedTime,
    required bool isPaused,
    int hoursElapsed = 0,
  }) async {
    if (!_isInitialized || !_hasNotificationPermissions) {
      if (kDebugMode) {
        print('NotificationService: Cannot show notification - not initialized or no permissions');
      }
      return;
    }

    try {
      // Create title with hourly reminder badge
      String title;
      if (isPaused) {
        title = hoursElapsed > 0 ? 'Session Paused (${hoursElapsed}h)' : 'Session Paused';
      } else {
        title = hoursElapsed > 0 ? '⏰ Active Session (${hoursElapsed}h)' : 'Active Session';
      }
      
      final body = elapsedTime; // Show time directly without "Elapsed:" prefix

      // Android notification details  
      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        _timerChannelId,
        _timerChannelName,
        channelDescription: _timerChannelDescription,
        // Slightly higher importance for long sessions (hourly reminder)
        importance: hoursElapsed > 0 ? Importance.defaultImportance : Importance.low,
        priority: Priority.high,
        ongoing: !isPaused, // Keep notification persistent when running
        autoCancel: false,
        showWhen: false,
        usesChronometer: false,
        playSound: false,
        enableVibration: false,
        category: AndroidNotificationCategory.stopwatch,
        visibility: NotificationVisibility.public,
        // Additional properties for 19.4.1 compatibility
        silent: true,
      );

      // iOS notification details
      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
        interruptionLevel: InterruptionLevel.passive,
      );

      final NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.show(
        _timerNotificationId,
        title,
        body,
        platformChannelSpecifics,
      );

      if (kDebugMode) {
        print('NotificationService: Timer notification shown - $title: $body');
      }
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Failed to show timer notification: $e');
      }
    }
  }

  /// Hide timer notification
  Future<void> hideTimerNotification() async {
    if (!_isInitialized) return;

    try {
      await _notifications.cancel(_timerNotificationId);
      
      if (kDebugMode) {
        print('NotificationService: Timer notification hidden');
      }
    } catch (e) {
      if (kDebugMode) {
        print('NotificationService: Failed to hide timer notification: $e');
      }
    }
  }

  /// Check if notifications are supported and permissions are granted
  bool get canShowNotifications => _isInitialized && _hasNotificationPermissions;

  /// Get notification permissions status
  bool get hasPermissions => _hasNotificationPermissions;

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
}