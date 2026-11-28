import 'package:flutter_application_adatan/core/database/database_helper.dart';
import 'package:flutter_application_adatan/providers/habit_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the "only future dates are blocked" rule at its source: whatever the
/// entry point (date arrows, history heatmap, shell), the selected day can
/// never move past today.
void main() {
  final today = DateTime(2026, 11, 24);

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(
          DatabaseHelper.memory(today: today),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('starts on today', () {
    expect(container().read(selectedDayProvider), today);
  });

  test('selecting a future day snaps back to today', () {
    final c = container();
    c.read(selectedDayProvider.notifier).select(DateTime(2026, 11, 30));
    expect(c.read(selectedDayProvider), today);
  });

  test('selecting a past day is honoured', () {
    final c = container();
    c.read(selectedDayProvider.notifier).select(DateTime(2026, 11, 10));
    expect(c.read(selectedDayProvider), DateTime(2026, 11, 10));
  });

  test('shifting forward stops at today however far back you start', () {
    final c = container();
    final notifier = c.read(selectedDayProvider.notifier);
    notifier.select(DateTime(2026, 11, 10));
    for (var i = 0; i < 30; i++) {
      notifier.shift(1);
    }
    expect(c.read(selectedDayProvider), today);
  });

  test('shifting back then forward lands on today and stops', () {
    final c = container();
    final notifier = c.read(selectedDayProvider.notifier);
    notifier.shift(-1);
    expect(c.read(selectedDayProvider), DateTime(2026, 11, 23));
    notifier.shift(1);
    expect(c.read(selectedDayProvider), today);
    notifier.shift(1);
    expect(c.read(selectedDayProvider), today, reason: 'no overshoot');
  });

  test('a future day is never reachable from today', () {
    final c = container();
    final notifier = c.read(selectedDayProvider.notifier);
    for (final days in <int>[1, 2, 365]) {
      notifier.shift(days);
      expect(c.read(selectedDayProvider), today);
    }
  });
}
