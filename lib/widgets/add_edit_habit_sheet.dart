import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/formatting.dart';
import '../models/habit_model.dart';
import '../models/habit_draft.dart';

/// Opens the add/edit habit bottom sheet.
///
/// Pass [habit] to edit an existing definition. Resolves to a [HabitDraft].
Future<HabitDraft?> showAddEditHabitSheet(
  BuildContext context, {
  HabitModel? habit,
}) {
  return showModalBottomSheet<HabitDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _AddEditHabitSheet(habit: habit),
  );
}

class _AddEditHabitSheet extends StatefulWidget {
  const _AddEditHabitSheet({this.habit});

  final HabitModel? habit;

  @override
  State<_AddEditHabitSheet> createState() => _AddEditHabitSheetState();
}

class _AddEditHabitSheetState extends State<_AddEditHabitSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _altController;

  late TimeBlock _block;
  late Set<int> _days;
  late bool _isHighEffort;
  late int _hour;
  late int _minute;
  int? _reminderMinute;
  String? _error;

  bool get _isEditing => widget.habit != null;

  static const List<String> _dayLabels = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _nameController = TextEditingController(text: habit?.title ?? '');
    _altController = TextEditingController(
      text: habit?.recoveryAlternative ?? '',
    );
    _block = habit?.block ?? TimeBlock.pagi;
    _days = Set<int>.of(habit?.days ?? <int>{1, 2, 3, 4, 5, 6, 7});
    _isHighEffort = habit?.isHighEffort ?? false;
    _hour = habit?.hour ?? 6;
    _minute = habit?.minute ?? 0;
    _reminderMinute = habit?.reminderMinute ?? (_hour * 60 + _minute);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _altController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
      _reminderMinute ??= picked.hour * 60 + picked.minute;
    });
  }

  Future<void> _pickReminder() async {
    final value = _reminderMinute ?? _hour * 60 + _minute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _reminderMinute = picked.hour * 60 + picked.minute);
  }

  void _submit() {
    final title = _nameController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Nama habit wajib diisi.');
      return;
    }
    if (_days.isEmpty) {
      setState(() => _error = 'Pilih minimal satu hari.');
      return;
    }
    final alt = _altController.text.trim();
    if (_isHighEffort && alt.isEmpty) {
      setState(() => _error = 'Isi alternatif ringan untuk Recovery Mode.');
      return;
    }
    Navigator.of(context).pop(
      HabitDraft(
        title: title,
        block: _block,
        hour: _hour,
        minute: _minute,
        days: Set<int>.of(_days),
        isHighEffort: _isHighEffort,
        recoveryAlternative: _isHighEffort ? alt : null,
        reminderMinute: _reminderMinute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final activeDays = _days.length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.margin,
                AppTheme.spaceMd,
                AppTheme.spaceSm,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _isEditing
                              ? 'Sunting Kebiasaan'
                              : 'Tambah Kebiasaan Baru',
                          style: textTheme.headlineSmall!.copyWith(
                            color: AppTheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Atur jadwalnya, ulangi setiap hari.',
                          style: textTheme.labelSmall!.copyWith(
                            color: AppTheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: AppTheme.touchTarget,
                    height: AppTheme.touchTarget,
                    child: IconButton(
                      tooltip: 'Tutup form',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.margin,
                  AppTheme.spaceLg,
                  AppTheme.margin,
                  AppTheme.spaceLg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      style: textTheme.titleSmall!.copyWith(
                        color: AppTheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Nama Habit / Latihan',
                        hintText: 'Misal: Pull-up 12 Reps',
                        filled: true,
                        fillColor: AppTheme.surfaceContainerLow,
                        suffixIcon: const Icon(
                          Icons.directions_run,
                          color: AppTheme.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppTheme.cardBorderRadius,
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spaceLg),
                    const _FieldLabel('Waktu Pelaksanaan'),
                    const SizedBox(height: AppTheme.spaceSm),
                    _SegmentedBlockPicker(
                      value: _block,
                      onChanged: (value) => setState(() => _block = value),
                    ),
                    const SizedBox(height: AppTheme.spaceLg),
                    Row(
                      children: <Widget>[
                        const _FieldLabel('Jadwal Hari'),
                        const Spacer(),
                        Text(
                          '$activeDays Sesi / Pekan',
                          style: textTheme.labelSmall!.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        for (var day = 1; day <= 7; day++)
                          _DayPill(
                            label: _dayLabels[day - 1],
                            selected: _days.contains(day),
                            onTap: () => setState(() {
                              if (!_days.remove(day)) _days.add(day);
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceLg),
                    Row(
                      children: <Widget>[
                        const _FieldLabel('Jam Pelaksanaan'),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.wb_twilight, size: 17),
                          label: Text(
                            Fmt.hhmm(_hour, _minute),
                            style: AppTheme.tabular(
                              textTheme.titleSmall!.copyWith(
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spaceMd),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceContainerLow,
                        borderRadius: AppTheme.cardBorderRadius,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Text(
                                          'Habit Intensitas Tinggi / Berat',
                                          style: textTheme.titleSmall!.copyWith(
                                            color: AppTheme.onSurface,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.bolt,
                                          size: 15,
                                          color: AppTheme.tertiary,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      'Aktifkan penyesuaian saat Recovery Mode',
                                      maxLines: 2,
                                      style: textTheme.labelSmall!.copyWith(
                                        color: AppTheme.onSurfaceVariant,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _isHighEffort,
                                onChanged: (value) =>
                                    setState(() => _isHighEffort = value),
                              ),
                            ],
                          ),
                          if (_isHighEffort) ...<Widget>[
                            const SizedBox(height: AppTheme.spaceSm),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.tertiaryFixed.withValues(
                                  alpha: 0.55,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppTheme.tertiaryFixedDim,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.subdirectory_arrow_right,
                                        size: 14,
                                        color: AppTheme.tertiary,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'ALTERNATIF SAAT RECOVERY MODE',
                                        style: textTheme.labelSmall!.copyWith(
                                          color: AppTheme.tertiary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 9.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceContainerLowest,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppTheme.tertiaryFixedDim,
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _altController,
                                      style: textTheme.bodySmall!.copyWith(
                                        color: AppTheme.onSurface,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: 'Subtitusi latihan ringan',
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spaceMd),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceContainerLowest,
                        borderRadius: AppTheme.cardBorderRadius,
                        border: Border.all(
                          color: AppTheme.surfaceContainerHigh,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.alarm,
                              size: 17,
                              color: AppTheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Waktu Notifikasi',
                                  style: textTheme.titleSmall!.copyWith(
                                    color: AppTheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  'Pengingat rutin harian',
                                  style: textTheme.labelSmall!.copyWith(
                                    color: AppTheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w400,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _pickReminder,
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  AppTheme.surfaceContainerLowest,
                              foregroundColor: AppTheme.onSurface,
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(
                                  color: AppTheme.surfaceContainerHigh,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  _reminderMinute == null
                                      ? 'Off'
                                      : '${Fmt.hhmm(_reminderMinute! ~/ 60, _reminderMinute! % 60)} WIB',
                                  style: AppTheme.tabular(
                                    textTheme.labelSmall!.copyWith(
                                      color: AppTheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(Icons.expand_more, size: 14),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...<Widget>[
                      const SizedBox(height: AppTheme.spaceMd),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.error_outline,
                            size: 15,
                            color: AppTheme.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _error!,
                              style: textTheme.labelSmall!.copyWith(
                                color: AppTheme.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.margin,
                AppTheme.spaceMd,
                AppTheme.margin,
                AppTheme.spaceMd,
              ),
              decoration: const BoxDecoration(
                color: AppTheme.surfaceContainerLowest,
                border: Border(
                  top: BorderSide(color: AppTheme.surfaceContainer),
                ),
              ),
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.add_task, size: 20),
                label: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Habit'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTheme.textTheme.labelSmall!.copyWith(
        color: AppTheme.onSurfaceVariant,
        letterSpacing: 0.9,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SegmentedBlockPicker extends StatelessWidget {
  const _SegmentedBlockPicker({required this.value, required this.onChanged});

  final TimeBlock value;
  final ValueChanged<TimeBlock> onChanged;

  static const Map<TimeBlock, IconData> _icons = <TimeBlock, IconData>{
    TimeBlock.pagi: Icons.wb_twilight,
    TimeBlock.siangSore: Icons.wb_sunny,
    TimeBlock.malam: Icons.bedtime,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: AppTheme.cardBorderRadius,
      ),
      child: Row(
        children: <Widget>[
          for (final block in TimeBlock.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Semantics(
                  selected: value == block,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onChanged(block),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      decoration: BoxDecoration(
                        color: value == block
                            ? AppTheme.inverseSurface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            _icons[block],
                            size: 14,
                            color: value == block
                                ? AppTheme.primaryFixed
                                : AppTheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              block.pillLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.textTheme.labelSmall!.copyWith(
                                color: value == block
                                    ? AppTheme.inverseOnSurface
                                    : AppTheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? AppTheme.inverseSurface
                : AppTheme.surfaceContainerLow,
          ),
          child: Text(
            label,
            style: AppTheme.textTheme.labelSmall!.copyWith(
              color: selected
                  ? AppTheme.inverseOnSurface
                  : AppTheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
          ),
        ),
      ),
    );
  }
}
