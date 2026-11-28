import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../providers/habit_provider.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

/// Three-tab shell. The shell owns which tab is visible; the selected day lives
/// in Riverpod so History and Today stay in sync.
class MainNavigation extends ConsumerStatefulWidget {
  const MainNavigation({super.key});

  @override
  ConsumerState<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<MainNavigation> {
  int _index = 0;

  void _openDay(DateTime day) {
    ref.read(selectedDayProvider.notifier).select(day);
    setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          const HomeScreen(),
          HistoryScreen(onOpenDay: _openDay),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        index: _index,
        onChanged: (value) => setState(() => _index = value),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<String> _labels = <String>['Today', 'History', 'Settings'];
  static const List<IconData> _icons = <IconData>[
    Icons.event_available,
    Icons.calendar_month,
    Icons.tune,
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: AppTheme.surfaceContainer, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: 'Tab ${_labels[i]}',
                    child: InkWell(
                      onTap: () => onChanged(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            _icons[i],
                            size: 23,
                            color: i == index
                                ? AppTheme.primary
                                : AppTheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _labels[i],
                            style: AppTheme.textTheme.labelSmall!.copyWith(
                              color: i == index
                                  ? AppTheme.primary
                                  : AppTheme.onSurfaceVariant,
                              fontWeight: i == index
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
