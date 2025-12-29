import 'dart:math';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:shared_preferences/shared_preferences.dart';

/// Service for managing notifications and scheduling
class NotificationService {
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _lastScheduledKey = 'last_scheduled_date';
  static const String _scheduledTimeKey = 'scheduled_time';

  static const int _notificationId = 1;
  static const String _channelId = 'onesec_daily';
  static const String _channelName = 'Daily Reminder';
  static const String _channelDescription =
      'Reminder to record your daily one-second video';

  // Notification time window (9 AM to 9 PM)
  static const int startHour = 9;
  static const int endHour = 21;

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  SharedPreferences? _prefs;
  final Random _random = Random();

  /// Callback for when notification is tapped
  Function()? onNotificationTapped;

  /// Initialize the notification service
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    // Initialize timezone data
    tz_data.initializeTimeZones();

    // Initialize notification settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    // Create notification channel for Android
    await _createNotificationChannel();
  }

  /// Create Android notification channel
  Future<void> _createNotificationChannel() async {
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  /// Handle notification tap
  void _onNotificationResponse(NotificationResponse response) {
    onNotificationTapped?.call();
  }

  /// Check if notifications are enabled
  bool areNotificationsEnabled() {
    return _prefs?.getBool(_notificationsEnabledKey) ?? true;
  }

  /// Enable or disable notifications
  Future<void> setNotificationsEnabled(bool enabled) async {
    await _prefs?.setBool(_notificationsEnabledKey, enabled);

    if (enabled) {
      await scheduleNextNotification();
    } else {
      await cancelAllNotifications();
    }
  }

  /// Generate a pseudo-random time between startHour and endHour
  DateTime _generateRandomTime(DateTime date) {
    // Generate random hour between startHour and endHour (exclusive of endHour)
    final hour = startHour + _random.nextInt(endHour - startHour);
    final minute = _random.nextInt(60);
    final second = _random.nextInt(60);

    return DateTime(date.year, date.month, date.day, hour, minute, second);
  }

  /// Get the next notification date (tomorrow if today's window has passed)
  DateTime _getNextNotificationDate() {
    final now = DateTime.now();

    // If it's past the end hour, schedule for tomorrow
    if (now.hour >= endHour) {
      return now.add(const Duration(days: 1));
    }

    // If it's before start hour, schedule for today
    if (now.hour < startHour) {
      return now;
    }

    // We're within the window - schedule for today but at a random time after now
    return now;
  }

  /// Schedule the next daily notification
  Future<void> scheduleNextNotification() async {
    if (!areNotificationsEnabled()) {
      return;
    }

    // Cancel any existing scheduled notifications
    await cancelAllNotifications();

    final nextDate = _getNextNotificationDate();
    var scheduledTime = _generateRandomTime(nextDate);

    // Make sure the scheduled time is in the future
    final now = DateTime.now();
    if (scheduledTime.isBefore(now)) {
      // Try to schedule later today if possible
      if (now.hour < endHour - 1) {
        // Generate a time between now and end hour
        final remainingHours = endHour - now.hour - 1;
        final randomHour =
            now.hour + 1 + _random.nextInt(remainingHours.clamp(1, 12));
        scheduledTime = DateTime(
          now.year,
          now.month,
          now.day,
          randomHour.clamp(now.hour + 1, endHour - 1),
          _random.nextInt(60),
        );
      } else {
        // Schedule for tomorrow
        final tomorrow = now.add(const Duration(days: 1));
        scheduledTime = _generateRandomTime(tomorrow);
      }
    }

    // Convert to TZDateTime
    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);

    // Schedule the notification
    await _notifications.zonedSchedule(
      _notificationId,
      '📹 OneSec Moment!',
      'Time to capture a one-second glimpse of your day!',
      tzScheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
          category: AndroidNotificationCategory.reminder,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: null, // One-time notification
    );

    // Save the scheduled time
    await _prefs?.setString(_lastScheduledKey, now.toIso8601String());
    await _prefs?.setString(_scheduledTimeKey, scheduledTime.toIso8601String());

    print('Notification scheduled for: $scheduledTime');
  }

  /// Get the next scheduled notification time (if any)
  DateTime? getScheduledTime() {
    final timeStr = _prefs?.getString(_scheduledTimeKey);
    if (timeStr == null) return null;

    try {
      final scheduled = DateTime.parse(timeStr);
      // Only return if it's in the future
      if (scheduled.isAfter(DateTime.now())) {
        return scheduled;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Cancel all scheduled notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
    await _prefs?.remove(_scheduledTimeKey);
  }

  /// Show an immediate test notification
  Future<void> showTestNotification() async {
    await _notifications.show(
      0,
      '📹 OneSec Moment!',
      'Time to capture a one-second glimpse of your day!',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  /// Reschedule notification after video is recorded
  /// This schedules for the next day
  Future<void> rescheduleAfterRecording() async {
    if (!areNotificationsEnabled()) {
      return;
    }

    await cancelAllNotifications();

    // Schedule for tomorrow
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final scheduledTime = _generateRandomTime(tomorrow);
    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);

    await _notifications.zonedSchedule(
      _notificationId,
      '📹 OneSec Moment!',
      'Time to capture a one-second glimpse of your day!',
      tzScheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

    await _prefs?.setString(_scheduledTimeKey, scheduledTime.toIso8601String());
    print('Next notification scheduled for: $scheduledTime');
  }
}
