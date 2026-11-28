import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/habit_provider.dart';
import '../../providers/settings_provider.dart';
import 'notification_service.dart';
import 'reminder_schedule.dart';

/// Keeps the platform's pending notifications in step with the app's data.
///
/// Re-syncs on:
/// * startup (asks for the runtime notification and exact-alarm permissions),
/// * every data mutation, via [dataRevisionProvider],
/// * every app resume, so the schedule survives long foreground gaps and the
///   daily evaluation message rolls over to the new day.
class NotificationSync {
  NotificationSync(this._ref);

  final Ref _ref;
  bool _applying = false;
  bool _pending = false;

  Future<void> start() async {
    _report(await _ref.read(notificationServiceProvider).initialize());
    await apply();
  }

  Future<void> apply() async {
    // Serialise: a burst of checkbox taps must not interleave cancelAll() with
    // zonedSchedule() calls from another run.
    if (_applying) {
      _pending = true;
      return;
    }
    _applying = true;
    try {
      do {
        _pending = false;
        final plan = _ref.read(reminderPlanProvider);
        final service = _ref.read(notificationServiceProvider);
        await service.applySchedule(plan);
        // applySchedule re-checks the exact-alarm permission on every run, and
        // it can degrade to inexact when Android refuses an exact alarm, so the
        // status the UI shows is refreshed from what actually happened.
        final status = _ref.read(notificationStatusProvider);
        if (status != null) {
          _report(
            NotificationPermissionStatus(
              notificationsGranted: status.notificationsGranted,
              exactAlarmsGranted: status.exactAlarmsGranted,
              alarmMode: service.alarmMode,
            ),
            log: false,
          );
        }
        debugPrintNotification(
          'scheduled ${plan.length} reminders in ${service.alarmMode.name} mode '
          '(${plan.where((r) => r.repeat == RepeatRule.weekly).length} habit, '
          '${plan.where((r) => r.repeat == RepeatRule.daily).length} '
          'evaluation)',
        );
      } while (_pending);
    } finally {
      _applying = false;
    }
  }

  /// Publishes [status] for the UI (and logs it when [log] is set).
  void _report(NotificationPermissionStatus status, {bool log = true}) {
    if (log) {
      debugPrintNotification(
        'permissions: notifications=${status.notificationsGranted} '
        'exactAlarms=${status.exactAlarmsGranted} mode=${status.alarmMode.name}',
      );
    }
    _ref.read(notificationStatusProvider.notifier).report(status);
  }
}

final notificationSyncProvider = Provider<NotificationSync>(
  NotificationSync.new,
);
