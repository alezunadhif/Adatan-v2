import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';

/// Values collected by [showMilestoneEditSheet].
class MilestoneDraft {
  const MilestoneDraft({
    required this.title,
    required this.date,
    required this.show,
  });

  /// Goal name; null when the user cleared it.
  final String? title;

  /// Target date; null when the user cleared it.
  final DateTime? date;

  /// Whether the countdown card renders on the Today screen.
  final bool show;
}

/// `MilestoneEditSheet` — edits the main target (`PRD.md` §3, Modals):
/// visibility toggle, name, target date, save.
///
/// Resolves to a [MilestoneDraft], or null when dismissed.
Future<MilestoneDraft?> showMilestoneEditSheet(
  BuildContext context, {
  required String? title,
  required DateTime? date,
  required bool show,
}) {
  return showModalBottomSheet<MilestoneDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _MilestoneEditSheet(
      initialTitle: title,
      initialDate: date,
      initialShow: show,
    ),
  );
}

class _MilestoneEditSheet extends StatefulWidget {
  const _MilestoneEditSheet({
    required this.initialTitle,
    required this.initialDate,
    required this.initialShow,
  });

  final String? initialTitle;
  final DateTime? initialDate;
  final bool initialShow;

  @override
  State<_MilestoneEditSheet> createState() => _MilestoneEditSheetState();
}

class _MilestoneEditSheetState extends State<_MilestoneEditSheet> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.initialTitle ?? '',
  );

  late bool _show = widget.initialShow;
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 20),
      helpText: 'Tanggal Target',
      cancelText: 'Batal',
      confirmText: 'Simpan',
    );
    if (picked == null || !mounted) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  void _save() {
    final title = _titleController.text.trim();
    Navigator.of(context).pop(
      MilestoneDraft(
        title: title.isEmpty ? null : title,
        date: _date,
        show: _show,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final target = _date;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
              'Target & Countdown Utama',
              style: textTheme.headlineSmall!.copyWith(
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Nama target dan tanggalnya sepenuhnya milikmu — tidak ada '
              'tanggal bawaan.',
              style: textTheme.bodySmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceMd,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerLow,
                borderRadius: AppTheme.cardBorderRadius,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Tampilkan Kartu Target di Home',
                          style: textTheme.titleSmall!.copyWith(
                            color: AppTheme.onSurface,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Matikan untuk menyembunyikan hitungan hari',
                          style: textTheme.labelSmall!.copyWith(
                            color: AppTheme.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _show,
                    onChanged: (value) => setState(() => _show = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.words,
              style: textTheme.titleSmall!.copyWith(
                color: AppTheme.onSurface,
              ),
              decoration: InputDecoration(
                labelText: 'Nama Target / Milestone',
                hintText: 'Misal: Half Marathon, Ujian Sertifikasi',
                filled: true,
                fillColor: AppTheme.surfaceContainerLow,
                prefixIcon: const Icon(
                  Icons.flag_outlined,
                  color: AppTheme.primary,
                ),
                border: OutlineInputBorder(
                  borderRadius: AppTheme.cardBorderRadius,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            InkWell(
              onTap: _pickDate,
              borderRadius: AppTheme.cardBorderRadius,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceMd,
                  vertical: AppTheme.spaceMd,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLow,
                  borderRadius: AppTheme.cardBorderRadius,
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.event_outlined,
                      size: 18,
                      color: AppTheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Tanggal Target',
                            style: textTheme.titleSmall!.copyWith(
                              color: AppTheme.onSurface,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            target == null
                                ? 'Belum dipilih'
                                : '${Fmt.longDate(target)} '
                                      '(${Fmt.daysUntil(DateTime.now(), target)} hari lagi)',
                            style: textTheme.labelSmall!.copyWith(
                              color: target == null
                                  ? AppTheme.onSurfaceVariant
                                  : AppTheme.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppTheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            if (target != null) ...<Widget>[
              const SizedBox(height: AppTheme.spaceSm),
              TextButton.icon(
                onPressed: () => setState(() => _date = null),
                icon: const Icon(Icons.event_busy_outlined, size: 16),
                label: const Text('Kosongkan tanggal target'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.error,
                  textStyle: textTheme.labelSmall,
                  minimumSize: const Size(0, 36),
                ),
              ),
            ],
            const SizedBox(height: AppTheme.spaceMd),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check, size: 20),
              label: const Text('Simpan Target'),
            ),
          ],
        ),
      ),
    );
  }
}
