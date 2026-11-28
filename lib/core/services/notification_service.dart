import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../constants/accountability_quotes.dart';
import 'reminder_schedule.dart';

/// All reminder times are Jakarta wall clock.
const String kAdatanTimeZone = 'Asia/Jakarta';

/// How Android actually holds the pending reminders.
///
/// [inexact] is a degradation, not a failure. From API 31 the user can refuse
/// `SCHEDULE_EXACT_ALARM`, and the plugin then rejects every
/// `exactAllowWhileIdle` write with `exact_alarms_not_permitted`. An
/// `inexactAllowWhileIdle` alarm still fires — it may be late — so the reminder
/// survives instead of vanishing.
enum AlarmScheduleMode { exact, inexact }

/// Outcome of the permission round, so the UI can tell the user when Android
/// silently blocked or delayed reminders.
class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
    required this.alarmMode,
  });

  final bool notificationsGranted;

  /// Whether the user allowed exact alarms. Always `true` below API 31, where
  /// the permission does not exist.
  final bool exactAlarmsGranted;

  /// The mode reminders are actually scheduled in. [AlarmScheduleMode.inexact]
  /// means they still fire, but can be late.
  final AlarmScheduleMode alarmMode;

  bool get allGranted => notificationsGranted && exactAlarmsGranted;

  bool get remindersExact => alarmMode == AlarmScheduleMode.exact;
}

/// Boundary the app depends on. Tests substitute [NoopNotificationService].
abstract class NotificationService {
  /// Initialises the plugin (channel setup) and asks for the runtime
  /// permissions Android needs — `POST_NOTIFICATIONS` and `SCHEDULE_EXACT_ALARM`
  /// — on startup. Safe to call more than once.
  Future<NotificationPermissionStatus> initialize();

  /// Replaces every pending reminder with [plan].
  Future<void> applySchedule(List<PlannedReminder> plan);

  /// Mode the most recent [applySchedule] ran in, so the UI can warn about a
  /// degraded (late but working) schedule.
  AlarmScheduleMode get alarmMode;

  /// Whether a reminder is currently scheduled for [id].
  Future<bool> isScheduled(int id);

  /// Fires a one-off pair so the user can verify on a real device that the
  /// popup, sound and vibration work: one immediately through `show()`, and one
  /// three seconds out through the same `zonedSchedule()` path the real
  /// reminders use. Returns false when nothing could be dispatched.
  Future<bool> sendTestNotification();
}

/// No-op implementation used in tests and on platforms without the plugin.
class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  AlarmScheduleMode get alarmMode => AlarmScheduleMode.inexact;

  @override
  Future<NotificationPermissionStatus> initialize() async =>
      const NotificationPermissionStatus(
        notificationsGranted: false,
        exactAlarmsGranted: false,
        alarmMode: AlarmScheduleMode.inexact,
      );

  @override
  Future<void> applySchedule(List<PlannedReminder> plan) async {}

  @override
  Future<bool> isScheduled(int id) async => false;

  @override
  Future<bool> sendTestNotification() async => false;
}

/// Real implementation backed by `flutter_local_notifications`.
class FlutterLocalNotificationService implements NotificationService {
  FlutterLocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialised = false;

  /// Effective schedule mode; [AlarmScheduleMode.inexact] until the permission
  /// round (or the first rejected write) proves exact alarms are allowed.
  AlarmScheduleMode _alarmMode = AlarmScheduleMode.inexact;

  @override
  AlarmScheduleMode get alarmMode => _alarmMode;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static const AndroidNotificationChannel _habitChannel =
      AndroidNotificationChannel(
        NotificationCopy.habitChannelId,
        NotificationCopy.habitChannelName,
        description: NotificationCopy.habitChannelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

  static const AndroidNotificationChannel _evaluationChannel =
      AndroidNotificationChannel(
        NotificationCopy.evaluationChannelId,
        NotificationCopy.evaluationChannelName,
        description: NotificationCopy.evaluationChannelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

  @override
  Future<NotificationPermissionStatus> initialize() async {
    if (_initialised) {
      // Still re-check: the user can revoke either permission in Settings.
      return _requestPermissions();
    }

    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(kAdatanTimeZone));

    await _initializePlugin();

    final android = _android;
    await android?.createNotificationChannel(_habitChannel);
    await android?.createNotificationChannel(_evaluationChannel);

    _initialised = true;
    return _requestPermissions();
  }

  /// Registers the plugin with the spec's status-bar icon, degrading to the
  /// launcher icon when that drawable is not in the installed APK.
  ///
  /// Only Dart names `@drawable/ic_stat_adatan`, so a release build's resource
  /// shrinker deletes it (see `android/app/src/main/res/raw/keep.xml`, which
  /// pins it). When it is gone the plugin answers `invalid_icon`, and without
  /// this fallback that single missing bitmap took every channel and every
  /// reminder down with it — silently, because the app still started fine. A
  /// plainer icon is a far better outcome than no reminder at all.
  Future<void> _initializePlugin() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_defaultIcon),
        ),
      );
    } on PlatformException catch (error) {
      if (error.code != _invalidIconErrorCode) rethrow;
      debugPrintNotification(
        'icon $_defaultIcon is not in this APK (${error.code}); '
        'retrying with $_fallbackIcon',
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_fallbackIcon),
        ),
      );
    }
  }

  Future<NotificationPermissionStatus> _requestPermissions() async {
    final android = _android;
    if (android == null) {
      _alarmMode = AlarmScheduleMode.exact;
      return const NotificationPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: true,
        alarmMode: AlarmScheduleMode.exact,
      );
    }

    // Android 13+ shows the runtime POST_NOTIFICATIONS prompt; below that the
    // call is a no-op that reports whether notifications are enabled at all.
    // A denial answers `false`, it does not throw.
    final notifications = await _requestNotificationsPermission(android);
    // Android 12+ needs the user to allow exact alarms, otherwise the OS
    // rejects our reminders outright. Below API 31 (and once granted) the
    // plugin completes with `true` without showing anything.
    final requested = await _requestExactAlarmsPermission(android);

    // What the user just answered is not the whole truth: the plugin checks
    // canScheduleExactAlarms() before every exact write, and the request can be
    // interrupted without the answer changing. Trust the check, and treat an
    // unreadable answer as "not permitted" so the schedule degrades instead of
    // throwing on the first reminder.
    final canScheduleExact = await _canScheduleExactAlarms(android);
    _alarmMode = canScheduleExact
        ? AlarmScheduleMode.exact
        : AlarmScheduleMode.inexact;
    debugPrintNotification(
      'permissions: notifications=$notifications exactAlarms=$requested '
      'canScheduleExact=$canScheduleExact',
    );

    return NotificationPermissionStatus(
      notificationsGranted: notifications,
      exactAlarmsGranted: canScheduleExact,
      alarmMode: _alarmMode,
    );
  }

  /// Whether the OS will accept an exact alarm. The plugin answers `true`
  /// without a prompt below API 31.
  Future<bool> _canScheduleExactAlarms(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } catch (error) {
      debugPrintNotification('canScheduleExactNotifications failed: $error');
      return false;
    }
  }

  /// A denial returns `false`; the only throw the plugin has here is a second
  /// request while one is already on screen, which must not break startup.
  Future<bool> _requestNotificationsPermission(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    try {
      return await android.requestNotificationsPermission() ?? true;
    } catch (error) {
      debugPrintNotification('requestNotificationsPermission failed: $error');
      return await android.areNotificationsEnabled() ?? true;
    }
  }

  Future<bool> _requestExactAlarmsPermission(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    try {
      return await android.requestExactAlarmsPermission() ?? false;
    } catch (error) {
      debugPrintNotification('requestExactAlarmsPermission failed: $error');
      return false;
    }
  }

  @override
  Future<void> applySchedule(List<PlannedReminder> plan) async {
    if (!_initialised) return;

    // We are the only producer of notifications, so a clean slate is simpler
    // and safer than diffing id sets across a rolling plan.
    await _plugin.cancelAll();

    // Re-check on every sync: the exact-alarm permission can be revoked (or
    // granted) in system settings while the app runs, and from API 33 Android
    // no longer auto-grants the manifest's SCHEDULE_EXACT_ALARM.
    final android = _android;
    if (android != null) {
      _alarmMode = await _canScheduleExactAlarms(android)
          ? AlarmScheduleMode.exact
          : AlarmScheduleMode.inexact;
    }
    debugPrintNotification(
      _alarmMode == AlarmScheduleMode.exact
          ? 'exact alarms permitted; scheduling exactAllowWhileIdle'
          : 'exact alarms NOT permitted; scheduling inexactAllowWhileIdle '
                '(reminders still fire, but can be late)',
    );

    var scheduled = 0;
    for (final reminder in plan) {
      if (!reminder.when.isAfter(DateTime.now())) continue;
      final ok = await _scheduleWithFallback(
        reminder.id,
        (mode) => _zonedSchedule(reminder, mode),
      );
      if (ok) scheduled++;
    }
    debugPrintNotification('scheduled $scheduled of ${plan.length} reminders');
  }

  AndroidScheduleMode get _androidScheduleMode =>
      _alarmMode == AlarmScheduleMode.exact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  /// Runs [schedule] in the current mode, retrying inexactly when Android
  /// rejects the exact alarm, and never letting one failure abort the rest of
  /// the plan. Returns whether the notification ended up scheduled.
  Future<bool> _scheduleWithFallback(
    int id,
    Future<void> Function(AndroidScheduleMode mode) schedule,
  ) async {
    try {
      await schedule(_androidScheduleMode);
      return true;
    } catch (error) {
      // The one recoverable rejection: API 31+ without SCHEDULE_EXACT_ALARM.
      final exactRejected =
          error is PlatformException &&
          error.code == _exactAlarmsNotPermittedErrorCode &&
          _alarmMode == AlarmScheduleMode.exact;
      if (!exactRejected) {
        debugPrintNotification('scheduling $id failed: $error');
        return false;
      }
      debugPrintNotification(
        'Android rejected the exact alarm for $id '
        '($_exactAlarmsNotPermittedErrorCode); retrying inexactly',
      );
      // Everything after this point degrades too: the OS has made its answer
      // clear, and a late reminder beats a missing one.
      _alarmMode = AlarmScheduleMode.inexact;
      try {
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
        return true;
      } catch (retryError) {
        debugPrintNotification('scheduling $id failed: $retryError');
        return false;
      }
    }
  }

  Future<void> _zonedSchedule(
    PlannedReminder reminder,
    AndroidScheduleMode mode,
  ) async {
    final isHabit = reminder.repeat == RepeatRule.weekly;
    final details = _details(
      isHabit
          ? NotificationCopy.habitChannelId
          : NotificationCopy.evaluationChannelId,
      isHabit
          ? NotificationCopy.habitChannelName
          : NotificationCopy.evaluationChannelName,
      isHabit
          ? NotificationCopy.habitChannelDescription
          : NotificationCopy.evaluationChannelDescription,
    );

    await _plugin.zonedSchedule(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      scheduledDate: tz.TZDateTime.from(reminder.when, tz.local),
      notificationDetails: details,
      androidScheduleMode: mode,
      matchDateTimeComponents: reminder.repeat == RepeatRule.weekly
          ? DateTimeComponents.dayOfWeekAndTime
          : DateTimeComponents.time,
    );
  }

  @override
  Future<bool> isScheduled(int id) async {
    final pending = await _plugin.pendingNotificationRequests();
    return pending.any((request) => request.id == id);
  }

  @override
  Future<bool> sendTestNotification() async {
    if (!_initialised) return false;

    // The immediate one fires and disappears; only the delayed one stays
    // pending, so that id is what tells us a check is already in flight.
    final pending = await _plugin.pendingNotificationRequests();
    if (pending.any((request) => request.id == _testScheduledId)) return false;

    await _plugin.show(
      id: _testId,
      title: NotificationCopy.testTitle,
      body: NotificationCopy.testBodyImmediate,
      notificationDetails: _details(
        NotificationCopy.habitChannelId,
        NotificationCopy.habitChannelName,
        NotificationCopy.habitChannelDescription,
      ),
    );

    // The same path — and the same exact-alarm fallback — the real reminders
    // use, so a green self-check means the schedule works on this device.
    return _scheduleWithFallback(
      _testScheduledId,
      (mode) => _plugin.zonedSchedule(
        id: _testScheduledId,
        title: NotificationCopy.testTitle,
        body: NotificationCopy.testBodyDelayed,
        scheduledDate: tz.TZDateTime.from(
          DateTime.now().add(_testDelay),
          tz.local,
        ),
        notificationDetails: _details(
          NotificationCopy.evaluationChannelId,
          NotificationCopy.evaluationChannelName,
          NotificationCopy.evaluationChannelDescription,
        ),
        androidScheduleMode: mode,
      ),
    );
  }

  /// Error code the Android plugin returns from `zonedSchedule` when
  /// `SCHEDULE_EXACT_ALARM` is not permitted on API 31+.
  static const String _exactAlarmsNotPermittedErrorCode =
      'exact_alarms_not_permitted';

  /// Status-bar icon named by the product spec. Kept through shrinking by
  /// `android/app/src/main/res/raw/keep.xml`.
  static const String _defaultIcon = '@drawable/ic_stat_adatan';

  /// Guaranteed to be in every APK: the manifest references it as the launcher
  /// icon. Only used when [_defaultIcon] is missing.
  static const String _fallbackIcon = '@mipmap/ic_launcher';

  /// Error code the Android plugin returns from `initialize` when the
  /// `defaultIcon` drawable is not in the installed APK.
  static const String _invalidIconErrorCode = 'invalid_icon';

  static const Duration _testDelay = Duration(seconds: 3);
  static const int _testId = 8000;
  static const int _testScheduledId = 8001;

  NotificationDetails _details(String id, String name, String description) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        channelDescription: description,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      ),
    );
  }
}

/// Android-only feature; other platforms get the no-op.
NotificationService createNotificationService() {
  if (kIsWeb || !Platform.isAndroid) return const NoopNotificationService();
  return FlutterLocalNotificationService();
}

/// Debug aid used by the notification self-check test.
void debugPrintNotification(String message) {
  if (kDebugMode) debugPrint('[Adatan notifications] $message');
}
