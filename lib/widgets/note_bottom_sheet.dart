import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/formatting.dart';

/// Bottom sheet for viewing, editing and clearing a habit note for one day.
///
/// Pops with the new note, `null` when dismissed, `''` when cleared.
Future<String?> showNoteBottomSheet(
  BuildContext context, {
  required String habitTitle,
  required DateTime day,
  required String? initialNote,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _NoteBottomSheet(
      habitTitle: habitTitle,
      day: day,
      initialNote: initialNote,
    ),
  );
}

class _NoteBottomSheet extends StatefulWidget {
  const _NoteBottomSheet({
    required this.habitTitle,
    required this.day,
    required this.initialNote,
  });

  final String habitTitle;
  final DateTime day;
  final String? initialNote;

  @override
  State<_NoteBottomSheet> createState() => _NoteBottomSheetState();
}

class _NoteBottomSheetState extends State<_NoteBottomSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialNote ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final hasExisting = widget.initialNote != null;

    return Padding(
      padding: EdgeInsets.only(
        left: AppTheme.margin,
        right: AppTheme.margin,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppTheme.spaceLg,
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
            'Catatan Latihan',
            style: textTheme.headlineSmall!.copyWith(
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${widget.habitTitle} • ${Fmt.dayMonthYear(widget.day)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall!.copyWith(
              color: AppTheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTheme.spaceLg),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: textTheme.bodyLarge!.copyWith(color: AppTheme.onSurface),
            decoration: InputDecoration(
              hintText: 'Misal: Form siku rapat, 30 total',
              filled: true,
              fillColor: AppTheme.surfaceContainerLow,
              contentPadding: const EdgeInsets.all(AppTheme.spaceMd),
              border: OutlineInputBorder(
                borderRadius: AppTheme.cardBorderRadius,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppTheme.cardBorderRadius,
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppTheme.cardBorderRadius,
                borderSide: const BorderSide(
                  color: AppTheme.primary,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spaceLg),
          Row(
            children: <Widget>[
              if (hasExisting) ...<Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(''),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: AppTheme.error,
                      side: const BorderSide(color: AppTheme.error),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppTheme.cardBorderRadius,
                      ),
                    ),
                    child: const Text('Hapus'),
                  ),
                ),
                const SizedBox(width: AppTheme.spaceSm),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Simpan Catatan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
