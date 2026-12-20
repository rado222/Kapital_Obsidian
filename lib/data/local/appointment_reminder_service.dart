import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules local reminders ahead of upcoming client appointments.
///
/// Degrades gracefully in tests or on platforms where local notifications are
/// unavailable or permission has been denied.
class AppointmentReminderService {
  AppointmentReminderService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'kapital_appointments';
  static const int _maxScheduledNotifications = 48;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _tzInitialized = false;

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<bool> _ensureInitialized() async {
    if (!_isSupportedPlatform) return false;
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    if (_initialized) return true;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Requests OS notification permission when the user enables reminders.
  Future<bool> requestPermissions() async {
    final ready = await _ensureInitialized();
    if (!ready) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final granted = await macPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  /// Reconciles local reminders for all upcoming scheduled appointments.
  Future<int> syncUpcomingReminders({
    required List<ClientAppointment> appointments,
    required Map<String, Client> clientsById,
    required int leadMinutes,
    required bool isEn,
    DateTime? now,
  }) async {
    final ready = await _ensureInitialized();
    if (!ready) return 0;

    try {
      await _plugin.cancelAll();
      if (leadMinutes <= 0) return 0;

      final current = now ?? DateTime.now();
      final horizon = current.add(const Duration(days: 14));
      final upcoming = appointments.where((a) {
        if (a.status != AppointmentStatus.scheduled) return false;
        final fireAt = a.scheduledAt.subtract(Duration(minutes: leadMinutes));
        return fireAt.isAfter(current) && a.scheduledAt.isBefore(horizon);
      }).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

      final timeFmt = DateFormat('HH:mm');
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          isEn ? 'Client Appointments' : 'Записи клиентов',
          channelDescription: isEn
              ? 'Reminders before scheduled client visits'
              : 'Напоминания перед запланированными визитами клиентов',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        macOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      var scheduled = 0;
      for (final appt in upcoming.take(_maxScheduledNotifications)) {
        final fireAt = appt.scheduledAt.subtract(
          Duration(minutes: leadMinutes),
        );
        final clientName =
            clientsById[appt.clientId]?.name ?? (isEn ? 'Client' : 'Клиент');
        final timeStr = timeFmt.format(appt.scheduledAt);
        final title = isEn
            ? 'Upcoming visit at $timeStr'
            : 'Скоро запись в $timeStr';
        final body = '$clientName — ${appt.serviceTitle}';

        await _plugin.zonedSchedule(
          id: _notificationIdFor(appt.id),
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(fireAt.toUtc(), tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: appt.id,
        );
        scheduled++;
      }
      return scheduled;
    } catch (_) {
      return 0;
    }
  }

  int _notificationIdFor(String appointmentId) {
    // Deterministic positive 31-bit FNV-1a hash per appointment ID.
    var hash = 0x811c9dc5;
    for (var i = 0; i < appointmentId.length; i++) {
      hash ^= appointmentId.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
