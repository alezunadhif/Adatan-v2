import 'package:material_ui/material_ui.dart';

import '../core/constants/default_templates.dart';
import '../core/theme/app_theme.dart';

/// Bottom sheet offering the three neutral starter packs.
///
/// Resolves to the chosen [TemplatePack], or null when dismissed. Nothing is
/// inserted by the sheet itself — the caller applies the pack.
Future<TemplatePack?> showTemplatePickerSheet(BuildContext context) {
  return showModalBottomSheet<TemplatePack>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => const _TemplatePickerSheet(),
  );
}

class _TemplatePickerSheet extends StatelessWidget {
  const _TemplatePickerSheet();

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.margin,
          AppTheme.spaceMd,
          AppTheme.margin,
          AppTheme.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: AppTheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Muat Template Cepat',
              style: textTheme.headlineSmall!.copyWith(
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Paket netral siap pakai. Kamu bisa menyunting atau menghapus '
              'isinya kapan saja.',
              style: textTheme.bodySmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            for (final pack in DefaultTemplates.packs)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spaceSm),
                child: _PackTile(pack: pack),
              ),
          ],
        ),
      ),
    );
  }
}

class _PackTile extends StatelessWidget {
  const _PackTile({required this.pack});

  final TemplatePack pack;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Material(
      color: AppTheme.surfaceContainerLow,
      borderRadius: AppTheme.cardBorderRadius,
      child: InkWell(
        borderRadius: AppTheme.cardBorderRadius,
        onTap: () => Navigator.of(context).pop(pack),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd,
            vertical: 10,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      pack.title,
                      style: textTheme.titleSmall!.copyWith(
                        color: AppTheme.onSurface,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      pack.subtitle,
                      maxLines: 2,
                      style: textTheme.labelSmall!.copyWith(
                        color: AppTheme.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pack.habitCount} habit',
                      style: textTheme.labelSmall!.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.add_circle_outline,
                size: 20,
                color: AppTheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
