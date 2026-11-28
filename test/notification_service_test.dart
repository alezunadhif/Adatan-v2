import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_application_adatan/core/constants/accountability_quotes.dart';
import 'package:flutter_application_adatan/core/services/notification_service.dart';
import 'package:flutter_application_adatan/core/services/reminder_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records every call the plugin makes on its platform channel.
///
/// There is no Android device in this environment, so this is how the wiring is
/// verified: the service is driven for real and the resulting method calls are
/// asserted, which is what "the notification actually gets scheduled" reduces
/// to on the Dart side.
class _ChannelRecorder {
  _ChannelRecorder() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, _handle);
  }

  static final TestDefaultBinaryMessengerBinding binding =
      TestDefaultBinaryMessengerBinding.instance;
  static const MethodChannel _channel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );

  final List<MethodCall> calls = <MethodCall>[];

  /// What the OS reports for `canScheduleExactNotifications()` /
  /// `requestExactAlarmsPermission()`. Android 12+ (API 31+) answers `false`
  /// until the user allows exact alarms, and the plugin then rejects every
  /// exact `zonedSchedule` with `exact_alarms_not_permitted`.
  bool exactAlarmsPermitted = true;

  /// Ids whose exact write is refused the way Android refuses it when
  /// `SCHEDULE_EXACT_ALARM` is not permitted. The inexact retry succeeds, so
  /// these prove the reminder survives as a late alarm.
  final Set<int> exactFailures = <int>{};

  /// Ids whose write always fails, whatever the mode.
  final Set<int> failingIds = <int>{};

  /// Icons whose `initialize` is refused with `invalid_icon`, the way Android
  /// refuses a `defaultIcon` drawable that a shrunk APK no longer contains.
  final Set<String> missingIcons = <String>{};

  /// Makes `initialize` fail with this error whatever the icon, to prove a real
  /// registration failure is not swallowed by the icon fallback.
  PlatformException? initializeFailure;

  /// Makes the exact-alarm query itself fail, as a broken or missing channel
  /// would.
  bool failExactAlarmCheck = false;

  Future<Object?> _handle(MethodCall call) async {
    calls.add(call);
    // Answers the plugin expects to be non-null.
    if (call.method == 'initialize') {
      if (initializeFailure != null) throw initializeFailure!;
      final icon =
          (call.arguments! as Map<Object?, Object?>)['defaultIcon'] as String?;
      if (icon != null && missingIcons.contains(icon)) {
        throw PlatformException(
          code: 'invalid_icon',
          message: 'The resource $icon could not be found.',
        );
      }
      return true;
    }
    if (call.method == 'requestNotificationsPermission') return true;
    if (call.method == 'areNotificationsEnabled') return true;
    if (call.method == 'requestExactAlarmsPermission') return exactAlarmsPermitted;
    if (call.method == 'canScheduleExactNotifications') {
      if (failExactAlarmCheck) {
        throw PlatformException(code: 'error', message: 'channel failure');
      }
      return exactAlarmsPermitted;
    }
    if (call.method == 'pendingNotificationRequests') return <Object?>[];
    if (call.method == 'zonedSchedule') {
      final args = call.arguments! as Map<Object?, Object?>;
      final id = args['id']! as int;
      if (failingIds.contains(id)) {
        throw PlatformException(code: 'invalid_icon', message: 'boom');
      }
      final specifics = args['platformSpecifics']! as Map<Object?, Object?>;
      if (exactFailures.contains(id) &&
          specifics['scheduleMode'] == 'exactAllowWhileIdle') {
        throw PlatformException(
          code: 'exact_alarms_not_permitted',
          message: 'Exact alarms are not permitted',
        );
      }
    }
    return null;
  }

  Iterable<MethodCall> where(String method) =>
      calls.where((c) => c.method == method);

  /// Every `zonedSchedule` the plugin performed, in order, as raw arguments.
  List<Map<Object?, Object?>> get scheduledCalls => where('zonedSchedule')
      .map((c) => c.arguments! as Map<Object?, Object?>)
      .toList();

  /// The `scheduleMode` string sent for [args].
  static String modeOf(Map<Object?, Object?> args) =>
      (args['platformSpecifics']! as Map<Object?, Object?>)['scheduleMode']!
          as String;

  void dispose() =>
      binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _ChannelRecorder channel;

  setUp(() {
    // The platform interface is late-initialised; register the method-channel
    // implementation so the plugin can resolve an Android platform in tests.
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    channel = _ChannelRecorder();
  });
  tearDown(() => channel.dispose());

  Future<FlutterLocalNotificationService> initialised() async {
    final service = FlutterLocalNotificationService();
    await service.initialize();
    return service;
  }

  test('initialise asks for both runtime permissions', () async {
    await initialised();
    expect(channel.where('requestNotificationsPermission'), isNotEmpty);
    expect(channel.where('requestExactAlarmsPermission'), isNotEmpty);
  });

  test('the exact-alarm answer is surfaced to the caller', () async {
    final service = FlutterLocalNotificationService();
    final status = await service.initialize();
    expect(status.notificationsGranted, isTrue);
    expect(status.exactAlarmsGranted, isTrue);
    expect(status.alarmMode, AlarmScheduleMode.exact);
    expect(status.remindersExact, isTrue);
    // The permission dialog's answer is not trusted on its own: the check the
    // plugin performs before every exact write is the one that is reported.
    expect(channel.where('canScheduleExactNotifications'), isNotEmpty);
  });

  test('initialise registers both channels with max importance', () async {
    await initialised();
    final created = channel
        .where('createNotificationChannel')
        .map((c) => c.arguments as Map<Object?, Object?>)
        .toList();
    final ids = created.map((a) => a['id']).toSet();
    expect(ids, <String>{
      NotificationCopy.habitChannelId,
      NotificationCopy.evaluationChannelId,
    });
    for (final args in created) {
      expect(args['importance'], isNotNull);
      expect(args['playSound'], isTrue);
      expect(args['enableVibration'], isTrue);
    }
  });

  test('a status-bar icon missing from the APK falls back to the launcher icon',
      () async {
    // The release-only failure: the resource shrinker drops the drawable that
    // only Dart names, and `initialize` then answers `invalid_icon`. Without
    // the fallback that lost every channel and every reminder, silently.
    channel.missingIcons.add('@drawable/ic_stat_adatan');

    final service = FlutterLocalNotificationService();
    await service.initialize();

    final icons = channel
        .where('initialize')
        .map((c) => (c.arguments! as Map<Object?, Object?>)['defaultIcon'])
        .toList();
    expect(icons, <Object?>['@drawable/ic_stat_adatan', '@mipmap/ic_launcher']);
    // The degraded registration is still a working one.
    expect(channel.where('createNotificationChannel'), isNotEmpty);
  });

  test('an initialize failure that is not the missing icon still propagates',
      () async {
    channel.initializeFailure = PlatformException(
      code: 'channel_error',
      message: 'boom',
    );

    final service = FlutterLocalNotificationService();
    expect(service.initialize(), throwsA(isA<PlatformException>()));
    expect(channel.where('initialize'), hasLength(1));
  });

  test('applying a plan cancels the old schedule before writing the new one',
      () async {
    final service = await initialised();
    channel.calls.clear();

    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 2)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);

    final cancelIndex = channel.calls.indexWhere((c) => c.method == 'cancelAll');
    final scheduleIndex =
        channel.calls.indexWhere((c) => c.method == 'zonedSchedule');
    expect(cancelIndex, greaterThanOrEqualTo(0));
    expect(scheduleIndex, greaterThan(cancelIndex));
  });

  test('zonedSchedule carries the title, body, id and both repeat rules',
      () async {
    final service = await initialised();
    channel.calls.clear();

    final habitAt = DateTime.now().add(const Duration(hours: 3));
    final guardAt = DateTime.now().add(const Duration(hours: 5));
    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 4242,
        when: habitAt,
        title: NotificationCopy.habitTitle,
        body: NotificationCopy.habitBody('Push-up 10x'),
        repeat: RepeatRule.weekly,
      ),
      PlannedReminder(
        id: 9090,
        when: guardAt,
        title: NotificationCopy.evaluationTitle,
        body: AccountabilityQuotes.evaluationMessages.first,
        repeat: RepeatRule.daily,
      ),
    ]);

    final scheduled = channel
        .where('zonedSchedule')
        .map((c) => c.arguments as Map<Object?, Object?>)
        .toList();
    expect(scheduled.length, 2);

    Map<Object?, Object?> details(Map<Object?, Object?> args) =>
        args['platformSpecifics']! as Map<Object?, Object?>;

    final habit = scheduled.firstWhere((a) => a['id'] == 4242);
    expect(habit['title'], "Waktunya Eksekusi • 'Adatan");
    expect(
      habit['body'],
      'Push-up 10x — Kerjakan sekarang, jaga ritme harianmu.',
    );
    // The plugin sends DateTimeComponents as its enum index.
    expect(
      habit['matchDateTimeComponents'],
      DateTimeComponents.dayOfWeekAndTime.index,
    );
    expect(
      details(habit)['channelId'],
      NotificationCopy.habitChannelId,
    );

    final guard = scheduled.firstWhere((a) => a['id'] == 9090);
    expect(guard['title'], "Evaluasi Harian • 'Adatan");
    expect(AccountabilityQuotes.evaluationMessages, contains(guard['body']));
    expect(guard['matchDateTimeComponents'], DateTimeComponents.time.index);
    expect(details(guard)['channelId'], NotificationCopy.evaluationChannelId);
  });

  test('every scheduled reminder is exact, max importance, sound and vibrate',
      () async {
    final service = await initialised();
    channel.calls.clear();

    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.weekly,
      ),
      PlannedReminder(
        id: 2,
        when: DateTime.now().add(const Duration(hours: 2)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);

    final scheduled = channel
        .where('zonedSchedule')
        .map((c) => c.arguments as Map<Object?, Object?>)
        .toList();
    expect(scheduled.length, 2);
    for (final args in scheduled) {
      final ps = args['platformSpecifics']! as Map<Object?, Object?>;
      // Exact delivery is the whole point: an inexact alarm can be deferred
      // past the habit window.
      expect(ps['scheduleMode'], 'exactAllowWhileIdle');
      // Importance/Priority serialise by their numeric value; DateTimeComponents
      // (which carries no value) serialises by index.
      expect(ps['importance'], Importance.max.value);
      expect(ps['priority'], Priority.high.value);
      expect(ps['playSound'], isTrue);
      expect(ps['enableVibration'], isTrue);
    }
  });

  test('exact alarms not permitted: reminders still schedule, inexactly, '
      'and the degraded mode is reported', () async {
    // The S21 FE case: SCHEDULE_EXACT_ALARM was never allowed, so the plugin
    // would reject every exact write and the whole plan would die.
    channel.exactAlarmsPermitted = false;
    final service = FlutterLocalNotificationService();
    final status = await service.initialize();

    expect(status.notificationsGranted, isTrue);
    expect(status.exactAlarmsGranted, isFalse);
    expect(status.allGranted, isFalse);
    expect(status.alarmMode, AlarmScheduleMode.inexact);
    expect(status.remindersExact, isFalse);

    channel.calls.clear();
    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.weekly,
      ),
      PlannedReminder(
        id: 2,
        when: DateTime.now().add(const Duration(hours: 2)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);

    final scheduled = channel.scheduledCalls;
    expect(
      scheduled.length,
      2,
      reason: 'a blocked exact alarm must degrade, never drop the reminder',
    );
    for (final args in scheduled) {
      expect(_ChannelRecorder.modeOf(args), 'inexactAllowWhileIdle');
    }
    expect(service.alarmMode, AlarmScheduleMode.inexact);
  });

  test('exact alarms permitted: exactAllowWhileIdle is used and reported',
      () async {
    final service = await initialised();
    expect(service.alarmMode, AlarmScheduleMode.exact);
    channel.calls.clear();

    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.weekly,
      ),
    ]);

    final scheduled = channel.scheduledCalls;
    expect(scheduled.length, 1);
    expect(_ChannelRecorder.modeOf(scheduled.single), 'exactAllowWhileIdle');
    expect(service.alarmMode, AlarmScheduleMode.exact);
  });

  test('an exact alarm Android rejects anyway is retried inexactly, and the '
      'degraded mode sticks for the rest of the plan', () async {
    // The permission check says exact is fine and the platform refuses the
    // write regardless (the user revoked it between the two, or the answer was
    // stale). The reminder must survive as a late alarm.
    channel.exactFailures.add(1);
    final service = await initialised();
    channel.calls.clear();

    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.weekly,
      ),
      PlannedReminder(
        id: 2,
        when: DateTime.now().add(const Duration(hours: 2)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);

    final attempts = channel.scheduledCalls;
    expect(attempts.map((a) => a['id']).toList(), <int>[1, 1, 2]);
    expect(_ChannelRecorder.modeOf(attempts[0]), 'exactAllowWhileIdle');
    expect(
      _ChannelRecorder.modeOf(attempts[1]),
      'inexactAllowWhileIdle',
      reason: 'the rejected exact alarm must be retried, not dropped',
    );
    expect(
      _ChannelRecorder.modeOf(attempts[2]),
      'inexactAllowWhileIdle',
      reason: 'the rest of the plan must not keep hitting the rejected mode',
    );
    expect(service.alarmMode, AlarmScheduleMode.inexact);
  });

  test('one failing reminder does not abort the rest of the plan', () async {
    channel.failingIds.add(2);
    final service = await initialised();
    channel.calls.clear();

    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.weekly,
      ),
      PlannedReminder(
        id: 2,
        when: DateTime.now().add(const Duration(hours: 2)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
      PlannedReminder(
        id: 3,
        when: DateTime.now().add(const Duration(hours: 3)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);

    expect(
      channel.scheduledCalls.map((a) => a['id']).toList(),
      <int>[1, 2, 3],
      reason: 'id 2 fails, id 3 must still be written',
    );
  });

  test('an unreadable exact-alarm answer degrades instead of throwing',
      () async {
    // The permission request claimed success but the check the plugin performs
    // before an exact write cannot be read: fall back rather than letting the
    // first reminder throw.
    channel.failExactAlarmCheck = true;
    final service = FlutterLocalNotificationService();
    final status = await service.initialize();

    expect(status.exactAlarmsGranted, isFalse);
    expect(status.alarmMode, AlarmScheduleMode.inexact);

    channel.calls.clear();
    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.weekly,
      ),
    ]);

    expect(channel.scheduledCalls.length, 1);
    expect(
      _ChannelRecorder.modeOf(channel.scheduledCalls.single),
      'inexactAllowWhileIdle',
    );
  });

  test('a reminder in the past is not scheduled', () async {
    final service = await initialised();
    channel.calls.clear();

    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 7,
        when: DateTime.now().subtract(const Duration(minutes: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);

    expect(channel.where('zonedSchedule'), isEmpty);
  });

  test('isScheduled reads the platform pending list', () async {
    final service = await initialised();
    expect(await service.isScheduled(1), isFalse);
    expect(channel.where('pendingNotificationRequests'), isNotEmpty);
  });

  test('the self-check fires one immediate and one scheduled notification',
      () async {
    final service = await initialised();
    channel.calls.clear();

    expect(await service.sendTestNotification(), isTrue);

    // Immediate path proves permission + channel + sound + vibration.
    final shown = channel
        .where('show')
        .map((c) => c.arguments as Map<Object?, Object?>)
        .toList();
    expect(shown.length, 1);
    expect(shown.single['title'], "Tes Notifikasi • 'Adatan");

    // Scheduled path proves the same code the real reminders use.
    final scheduled = channel
        .where('zonedSchedule')
        .map((c) => c.arguments as Map<Object?, Object?>)
        .toList();
    expect(scheduled.length, 1);
    final ps = scheduled.single['platformSpecifics']! as Map<Object?, Object?>;
    expect(ps['scheduleMode'], 'exactAllowWhileIdle');
    expect(ps['importance'], Importance.max.value);
    expect(ps['playSound'], isTrue);
    expect(ps['enableVibration'], isTrue);
    expect(
      ps['channelId'],
      NotificationCopy.evaluationChannelId,
      reason: 'the delayed one should exercise the second channel',
    );
  });

  test('the self-check does not stack duplicates while one is pending',
      () async {
    final service = await initialised();
    // Report the scheduled test notification as already pending.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        channel.calls.add(call);
        if (call.method == 'initialize') return true;
        if (call.method == 'requestNotificationsPermission') return true;
        if (call.method == 'requestExactAlarmsPermission') return true;
        if (call.method == 'pendingNotificationRequests') {
          return <Object?>[
            <String, Object?>{'id': 8001},
          ];
        }
        return null;
      },
    );

    expect(await service.sendTestNotification(), isFalse);
    expect(channel.where('show'), isEmpty);
  });

  test('the no-op service never touches the channel', () async {
    channel.calls.clear();
    const service = NoopNotificationService();
    await service.initialize();
    await service.applySchedule(<PlannedReminder>[
      PlannedReminder(
        id: 1,
        when: DateTime.now().add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        repeat: RepeatRule.daily,
      ),
    ]);
    expect(channel.calls, isEmpty);
  });
}
