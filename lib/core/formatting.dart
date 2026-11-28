/// Date/time and number formatting without a direct `intl` dependency.
///
/// Locale is fixed to Indonesian (`id_ID`) because that is the only audience.
abstract final class Fmt {
  static const List<String> _weekdayLong = <String>[
    'Senin', // Monday
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu', // Sunday
  ];

  static const List<String> _weekdayShort = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _monthShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthLong = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// `1..7` for Monday..Sunday (ISO-8601 weekday).
  static int isoWeekday(DateTime day) => day.weekday;

  /// `Senin`, `Selasa`, …
  static String weekdayLong(DateTime day) => _weekdayLong[day.weekday - 1];

  /// `Sen`, `Sel`, …
  static String weekdayShort(DateTime day) => _weekdayShort[day.weekday - 1];

  /// `Nov` — the month ticker label.
  static String monthShort(int month) => _monthShort[month - 1];

  /// `November` — used in full date labels.
  static String monthLong(int month) => _monthLong[month - 1];

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// `24 Nov` — compact day label in the Today header.
  static String dayMonth(DateTime day) =>
      '${day.day} ${monthShort(day.month)}';

  /// `Senin, 23 Nov` — recovered-screen header style.
  static String weekdayDayMonth(DateTime day) =>
      '${weekdayLong(day)}, ${dayMonth(day)}';

  /// `23 Nov 2026` — past-log banner.
  static String dayMonthYear(DateTime day) =>
      '${day.day} ${monthShort(day.month)} ${day.year}';

  /// `Nov 2026` — history month switcher.
  static String monthYear(DateTime day) =>
      '${monthShort(day.month)} ${day.year}';

  /// `21 Nov 2026` — selected-cell footer on the heatmap.
  static String longDate(DateTime day) =>
      '${day.day} ${monthLong(day.month)} ${day.year}';

  /// `05:00`.
  static String hhmm(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

  static String percent(double fraction) => '${(fraction * 100).round()}%';

  /// `3/3`, `0/2`.
  static String ratio(int done, int total) => '$done/$total';

  /// Human duration for recovery countdowns: `04:12:30`.
  static String countdown(Duration duration) {
    final d = duration.isNegative ? Duration.zero : duration;
    return '${_two(d.inHours)}:${_two(d.inMinutes % 60)}:${_two(d.inSeconds % 60)}';
  }

  /// `2026-11-24` — the canonical day key.
  static String isoDate(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${_two(day.month)}-${_two(day.day)}';

  /// Whole calendar days from [day] to [target]; negative once [target] has
  /// passed. The milestone countdown reads this.
  static int daysUntil(DateTime day, DateTime target) {
    final from = DateTime(day.year, day.month, day.day);
    final to = DateTime(target.year, target.month, target.day);
    return to.difference(from).inDays;
  }

  /// Parses `2026-11-24` into a local midnight `DateTime`, or null.
  static DateTime? parseIsoDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }
}
