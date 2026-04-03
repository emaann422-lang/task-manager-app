import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../models/task.dart';

/// Service for managing local notifications for tasks
/// 
/// Usage example:
/// ```dart
/// final notificationService = NotificationService();
/// await notificationService.initialize();
/// 
/// // Schedule a notification
/// final task = Task(...);
/// await notificationService.scheduleNotification(task);
/// 
/// // Cancel a notification
/// await notificationService.cancelNotification(taskId);
/// 
/// // Reschedule a notification
/// await notificationService.rescheduleNotification(updatedTask);
/// ```
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _customSoundPath;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Initialize timezone data
      tz.initializeTimeZones();

      // Android initialization settings
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization settings
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Request permissions for Android 13+
      await _requestPermissions();

      _initialized = true;
    } catch (e) {
      throw Exception('Failed to initialize notification service: $e');
    }
  }

  /// Request notification permissions
  Future<bool> _requestPermissions() async {
    try {
      final androidPlugin =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        final notificationPermission = await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
        return notificationPermission ?? false;
      }

      final iosPlugin = _notifications.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

      if (iosPlugin != null) {
        final granted = await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      return true;
    } catch (e) {
      // Log error but don't fail initialization
      return false;
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - can be extended to navigate to task details
    // For now, this is a placeholder for future functionality
  }

  /// Schedule a notification for a task
  /// Returns the notification ID (same as task ID)
  Future<int> scheduleNotification(Task task) async {
    try {
      if (!_initialized) {
        await initialize();
      }

      // Only schedule if task has both due date and due time
      if (task.dueDate == null || task.dueTime == null || task.id == null) {
        return -1;
      }

      // Combine due date and due time
      final scheduledDateTime = DateTime(
        task.dueDate!.year,
        task.dueDate!.month,
        task.dueDate!.day,
        task.dueTime!.hour,
        task.dueTime!.minute,
      );

      // Don't schedule notifications for past dates
      if (scheduledDateTime.isBefore(DateTime.now())) {
        return -1;
      }

      final notificationId = task.id!;

      // Configure notification details
      final androidDetails = AndroidNotificationDetails(
        'task_reminders',
        'Task Reminders',
        channelDescription: 'Notifications for task due dates',
        importance: Importance.high,
        priority: Priority.high,
        sound: _customSoundPath != null
            ? RawResourceAndroidNotificationSound(_customSoundPath!)
            : null,
      );

      final iosDetails = DarwinNotificationDetails(
        sound: _customSoundPath,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Schedule the notification
      await _notifications.zonedSchedule(
        notificationId,
        task.title,
        task.description ?? 'Task reminder',
        tz.TZDateTime.from(scheduledDateTime, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      return notificationId;
    } catch (e) {
      throw Exception('Failed to schedule notification: $e');
    }
  }

  /// Cancel a notification
  Future<void> cancelNotification(int notificationId) async {
    try {
      if (!_initialized) {
        await initialize();
      }

      await _notifications.cancel(notificationId);
    } catch (e) {
      throw Exception('Failed to cancel notification: $e');
    }
  }

  /// Reschedule a notification for a task
  /// This cancels the existing notification and schedules a new one
  Future<void> rescheduleNotification(Task task) async {
    try {
      if (task.id == null) return;

      // Cancel existing notification
      await cancelNotification(task.id!);

      // Schedule new notification
      await scheduleNotification(task);
    } catch (e) {
      throw Exception('Failed to reschedule notification: $e');
    }
  }

  /// Set a custom notification sound
  /// For Android: soundPath should be the name of the sound file in res/raw (without extension)
  /// For iOS: soundPath should be the name of the sound file in the app bundle
  Future<void> setNotificationSound(String soundPath) async {
    _customSoundPath = soundPath;
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_initialized) {
      await initialize();
    }

    await _notifications.cancelAll();
  }

  /// Get pending notifications (for debugging/testing)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    if (!_initialized) {
      await initialize();
    }

    return await _notifications.pendingNotificationRequests();
  }
}
