import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/export_service.dart';
import '../core/theme/app_theme.dart';
import '../providers/habit_provider.dart';

/// CSV export of one month of history, offered through the platform share
/// sheet. Nothing leaves the device until the user picks a destination.
class MonthExportRow extends ConsumerWidget {
  const MonthExportRow({super.key, required this.anchor});

  final DateTime anchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = AppTheme.textTheme;
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: AppTheme.cardBorderRadius,
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.file_download,
            size: 20,
            color: AppTheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Export Riwayat Bulanan (CSV)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final content = ref.read(habitActionsProvider).monthExport(anchor);
              final result = await const ExportService().shareMonthCsv(
                content: content,
                fileStem:
                    'adatan-${anchor.year}-${anchor.month.toString().padLeft(2, '0')}',
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      result.ok
                          ? 'Riwayat diekspor: ${result.path}'
                          : 'Export gagal: ${result.error}',
                    ),
                  ),
                );
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primary,
              textStyle: textTheme.titleSmall!.copyWith(
                fontWeight: FontWeight.w700,
              ),
              minimumSize: const Size(0, 36),
            ),
            child: const Text('Unduh Log'),
          ),
        ],
      ),
    );
  }
}
