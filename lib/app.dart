import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/database/database_helper.dart';
import 'core/services/notification_service.dart';
import 'core/services/notification_sync.dart';
import 'core/theme/app_theme.dart';
import 'providers/habit_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/main_navigation.dart';

/// Root widget: theme, Riverpod scope, tab shell.
class AdatanApp extends StatelessWidget {
  const AdatanApp({
    super.key,
    required this.repository,
    this.notificationService = const NoopNotificationService(),
  });

  final DatabaseHelper repository;

  /// Overridden by `main` with the real plugin-backed service. The default
  /// no-op keeps widget tests free of platform channels.
  final NotificationService notificationService;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: MaterialApp(
        title: "'Adatan v2",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeData,
        home: const _NotificationBootstrap(child: MainNavigation()),
      ),
    );
  }
}

/// Starts the notification pipeline once the scope exists, and re-syncs the
/// schedule whenever the app returns to the foreground.
class _NotificationBootstrap extends ConsumerStatefulWidget {
  const _NotificationBootstrap({required this.child});

  final Widget child;

  @override
  ConsumerState<_NotificationBootstrap> createState() =>
      _NotificationBootstrapState();
}

class _NotificationBootstrapState extends ConsumerState<_NotificationBootstrap>
    with WidgetsBindingObserver {
  NotificationSync? _sync;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // After the first frame: requesting permissions needs a live activity.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sync = ref.read(notificationSyncProvider);
      unawaited(_sync!.start());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_sync?.apply());
    }
  }

  @override
  Widget build(BuildContext context) {
    // Re-plan whenever the data changes.
    ref.listen(dataRevisionProvider, (_, _) => unawaited(_sync?.apply()));
    return widget.child;
  }
}
