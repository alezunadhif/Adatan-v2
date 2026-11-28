import 'dart:async';
import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show databaseFactoryFfi;

import '../../models/day_snapshot.dart';
import '../../models/habit_log_model.dart';
import '../../models/habit_model.dart';
import '../../models/weekday_stat.dart';
import '../formatting.dart';

/// Everything the UI needs, as an immutable value.
class DatabaseSnapshot {
  const DatabaseSnapshot({
    required this.habits,
    required this.logs,
    required this.recoveryDays,
    required this.todayKey,
    required this.evaluationMinute,
    this.milestoneTitle,
    this.milestoneDate,
    this.showMilestone = true,
  });

  final List<HabitModel> habits;

  /// `habitId_dayKey` -> log.
  final Map<String, HabitLogModel> logs;

  /// Day keys (`yyyy-MM-dd`) with Recovery Mode active.
  final Set<String> recoveryDays;

  final String todayKey;

  /// Minute of day for the nightly evaluation reminder (default 21:00).
  final int evaluationMinute;

  /// User-defined milestone ("Half Marathon", "Peluncuran Produk", …).
  final String? milestoneTitle;

  /// Target date of the milestone, or null when unconfigured.
  final DateTime? milestoneDate;

  /// Whether the countdown card renders on the Today screen.
  final bool showMilestone;

  bool isDone(String habitId, DateTime day) =>
      logs[HabitLogModel.keyFor(habitId, day)]?.done ?? false;

  String? noteFor(String habitId, DateTime day) =>
      logs[HabitLogModel.keyFor(habitId, day)]?.note;

  HabitModel? habitById(String id) {
    for (final habit in habits) {
      if (habit.id == id) return habit;
    }
    return null;
  }
}

/// Default minute of day (21:00) for the nightly evaluation reminder.
const int defaultEvaluationMinute = 21 * 60;

/// Database file name. Bumped from v1 (`adatan.db`) because the schema is not
/// migrated: `'Adatan v2` ships a clean, zero-seed database.
const String adatanDatabaseFileName = 'adatan_v2.db';

const String _metaEvaluationMinute = 'evaluation_minute';
const String _metaMilestoneTitle = 'milestone_title';
const String _metaMilestoneDate = 'milestone_date';
const String _metaMilestoneShow = 'milestone_show';

/// Backup format identity, so an import can refuse a foreign payload.
const String adatanBackupFormat = 'adatan.backup';
const int adatanBackupVersion = 2;

/// SQLite schema + state holder.
///
/// Design contract:
/// - **Zero seed.** `onCreate` creates four empty tables and nothing else: a
///   fresh install starts with `0` habits and an interactive empty state.
/// - **Reads and mutations are synchronous.** The authoritative state is the
///   in-memory [snapshot]; the widget tree never awaits disk.
/// - **Durability is queued.** Each mutation appends its SQL statements to a
///   serial write queue. Failures are captured, never thrown at the UI.
/// - **Weekday scheduling only.** A habit is applicable to a day purely by
///   `days` (ISO weekday); no query filters by `created_at`, so logging on any
///   past date works no matter when the habit was defined.
class DatabaseHelper {
  DatabaseHelper._(this._snapshot, this._database);

  final Database? _database;
  DatabaseSnapshot _snapshot;

  Future<void> _writeQueue = Future<void>.value();
  int _sortOrderHint = 0;

  DatabaseSnapshot get snapshot => _snapshot;

  /// Absolute path of the database file; null for an in-memory repository.
  String? get databasePath {
    final db = _database;
    if (db == null || db.path == inMemoryDatabasePath) return null;
    return db.path;
  }

  // ------------------------------------------------------------- bootstrap
  /// Opens (creating as needed) the zero-seed database at [path].
  ///
  /// [factory] defaults to sqflite's global factory, which the Android/iOS
  /// plugins install. Desktop and unit tests pass `databaseFactoryFfi`.
  static Future<DatabaseHelper> open({
    String? path,
    DatabaseFactory? factory,
  }) async {
    final dbPath = path ?? await _defaultPath();
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
    return DatabaseHelper._(await _readSnapshot(db), db);
  }

  /// Opens a private in-memory SQLite database (tests, no platform channels).
  static Future<DatabaseHelper> openInMemory({
    DatabaseFactory? factory,
    DateTime? today,
  }) async {
    final f = factory ?? databaseFactoryFfi;
    final db = await f.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        // Each in-memory open must be its own database; the default single
        // instance cache would make two repositories share one and closing
        // either would close both.
        singleInstance: false,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
    return DatabaseHelper._(await _readSnapshot(db, today: today), db);
  }

  /// Pure in-memory helper with no database. Used by widget tests and as the
  /// fallback where no writable directory exists. Starts empty unless habits
  /// are injected explicitly.
  factory DatabaseHelper.memory({
    DateTime? today,
    List<HabitModel>? habits,
    Map<String, HabitLogModel>? logs,
    Set<String>? recoveryDays,
    int? evaluationMinute,
    String? milestoneTitle,
    DateTime? milestoneDate,
    bool showMilestone = true,
  }) {
    final now = today ?? DateTime.now();
    return DatabaseHelper._(
      DatabaseSnapshot(
        habits: habits ?? <HabitModel>[],
        logs: logs ?? <String, HabitLogModel>{},
        recoveryDays: recoveryDays ?? <String>{},
        todayKey: Fmt.isoDate(DateTime(now.year, now.month, now.day)),
        evaluationMinute: evaluationMinute ?? defaultEvaluationMinute,
        milestoneTitle: milestoneTitle,
        milestoneDate: milestoneDate,
        showMilestone: showMilestone,
      ),
      null,
    );
  }

  static Future<String> _defaultPath() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return p.join(dir.path, adatanDatabaseFileName);
  }

  /// Waits for all queued writes to land. Tests and app teardown use this.
  Future<void> flush() => _writeQueue;

  Future<void> close() async {
    await _writeQueue;
    await _database?.close();
  }

  // --------------------------------------------------------------- schema
  static const int _schemaVersion = 2;

  static const String _tHabits = 'habits';
  static const String _tLogs = 'habit_logs';
  static const String _tDayState = 'day_state';
  static const String _tMeta = 'meta';

  /// Creates the empty v2 schema. Deliberately inserts **nothing**.
  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tHabits (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        block INTEGER NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        days TEXT NOT NULL,
        is_high_effort INTEGER NOT NULL DEFAULT 0,
        recovery_alternative TEXT,
        unit_label TEXT,
        reminder_minute INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $_tLogs (
        habit_id TEXT NOT NULL,
        day TEXT NOT NULL,
        done INTEGER NOT NULL DEFAULT 0,
        note TEXT,
        PRIMARY KEY (habit_id, day),
        FOREIGN KEY (habit_id) REFERENCES $_tHabits (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $_tDayState (
        day TEXT PRIMARY KEY,
        recovery INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $_tMeta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // Every aggregate query filters by day; index it for month scans.
    await db.execute('CREATE INDEX idx_habit_logs_day ON $_tLogs (day)');
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // v1 → v2: habits gained an activation switch, so a habit can be paused
    // without losing its history.
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE $_tHabits ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1',
      );
    }
  }

  // --------------------------------------------------------------- reading
  static Future<DatabaseSnapshot> _readSnapshot(
    Database db, {
    DateTime? today,
  }) async {
    final habitRows = await db.query(_tHabits, orderBy: 'sort_order');
    final logs = <String, HabitLogModel>{};
    for (final row in await db.query(_tLogs)) {
      final log = _logFromRow(row);
      if (log.habitId.isEmpty) continue;
      logs[log.key] = log;
    }
    final recoveryDays = (await db.query(
      _tDayState,
      where: 'recovery = 1',
    )).map((row) => row['day'] as String).toSet();

    final meta = <String, String>{};
    for (final row in await db.query(_tMeta)) {
      final key = row['key'] as String?;
      final value = row['value'] as String?;
      if (key != null && value != null) meta[key] = value;
    }

    final now = today ?? DateTime.now();
    return DatabaseSnapshot(
      habits: habitRows.map(_habitFromRow).toList(),
      logs: logs,
      recoveryDays: recoveryDays,
      todayKey: Fmt.isoDate(DateTime(now.year, now.month, now.day)),
      evaluationMinute:
          int.tryParse(meta[_metaEvaluationMinute] ?? '') ??
          defaultEvaluationMinute,
      milestoneTitle: _nonEmpty(meta[_metaMilestoneTitle]),
      milestoneDate: Fmt.parseIsoDate(meta[_metaMilestoneDate] ?? ''),
      showMilestone: meta[_metaMilestoneShow] != '0',
    );
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static HabitModel _habitFromRow(Map<String, Object?> row) {
    final days = <int>{};
    for (final part in (row['days'] as String? ?? '').split(',')) {
      final value = int.tryParse(part.trim());
      if (value != null && value >= 1 && value <= 7) days.add(value);
    }
    return HabitModel(
      id: row['id'] as String,
      title: row['title'] as String,
      block: TimeBlock.values[(row['block'] as int).clamp(
        0,
        TimeBlock.values.length - 1,
      )],
      hour: row['hour'] as int,
      minute: row['minute'] as int,
      days: days,
      isHighEffort: (row['is_high_effort'] as int? ?? 0) == 1,
      recoveryAlternative: _nonEmpty(row['recovery_alternative'] as String?),
      unitLabel: _nonEmpty(row['unit_label'] as String?),
      reminderMinute: row['reminder_minute'] as int?,
      isActive: (row['is_active'] as int? ?? 1) == 1,
    );
  }

  static HabitLogModel _logFromRow(Map<String, Object?> row) {
    final day = Fmt.parseIsoDate(row['day'] as String? ?? '') ?? DateTime(1970);
    return HabitLogModel(
      habitId: row['habit_id'] as String? ?? '',
      date: day,
      done: (row['done'] as int? ?? 0) == 1,
      note: _nonEmpty(row['note'] as String?),
    );
  }

  static Map<String, Object?> _habitToRow(HabitModel habit, int sortOrder) {
    final days = habit.days.toList()..sort();
    return <String, Object?>{
      'id': habit.id,
      'title': habit.title,
      'block': habit.block.index,
      'hour': habit.hour,
      'minute': habit.minute,
      'days': days.join(','),
      'is_high_effort': habit.isHighEffort ? 1 : 0,
      'recovery_alternative': habit.recoveryAlternative,
      'unit_label': habit.unitLabel,
      'reminder_minute': habit.reminderMinute,
      'is_active': habit.isActive ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  // ------------------------------------------------------- write plumbing
  /// Replaces the snapshot, then queues [statements] for durability.
  void _apply(
    DatabaseSnapshot next,
    FutureOr<void> Function(DatabaseExecutor db) statements,
  ) {
    _snapshot = next;
    final db = _database;
    if (db == null) return;
    _writeQueue = _writeQueue.then((_) async {
      try {
        await db.transaction((txn) async {
          await statements(txn);
        });
      } on Object catch (error, stack) {
        // A failed write must never take the session down, but it must be
        // visible in debug runs instead of silently losing durability.
        assert(() {
          debugPrint('Adatan: failed to persist mutation: $error\n$stack');
          return true;
        }());
      }
    });
  }

  DatabaseSnapshot _copy({
    List<HabitModel>? habits,
    Map<String, HabitLogModel>? logs,
    Set<String>? recoveryDays,
    int? evaluationMinute,
    String? milestoneTitle,
    bool clearMilestoneTitle = false,
    DateTime? milestoneDate,
    bool clearMilestoneDate = false,
    bool? showMilestone,
  }) {
    return DatabaseSnapshot(
      habits: habits ?? _snapshot.habits,
      logs: logs ?? _snapshot.logs,
      recoveryDays: recoveryDays ?? _snapshot.recoveryDays,
      todayKey: _snapshot.todayKey,
      evaluationMinute: evaluationMinute ?? _snapshot.evaluationMinute,
      milestoneTitle: clearMilestoneTitle
          ? null
          : (milestoneTitle ?? _snapshot.milestoneTitle),
      milestoneDate: clearMilestoneDate
          ? null
          : (milestoneDate ?? _snapshot.milestoneDate),
      showMilestone: showMilestone ?? _snapshot.showMilestone,
    );
  }

  Future<void> _putMeta(
    DatabaseExecutor db,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await db.delete(_tMeta, where: 'key = ?', whereArgs: <Object?>[key]);
      return;
    }
    await db.insert(_tMeta, <String, Object?>{
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ------------------------------------------------------------ mutations
  void toggleHabit(String habitId, DateTime day) =>
      setHabitDone(habitId, !isDone(habitId, day), day);

  void setHabitDone(String habitId, bool done, DateTime day) {
    final key = HabitLogModel.keyFor(habitId, day);
    final existing = _snapshot.logs[key];
    if (existing?.done == done) return;

    final note = existing?.note;
    final dayKey = Fmt.isoDate(day);
    final logs = Map<String, HabitLogModel>.of(_snapshot.logs);
    if (!done && (note == null || note.isEmpty)) {
      logs.remove(key);
    } else {
      logs[key] = (existing ?? HabitLogModel(habitId: habitId, date: day))
          .copyWith(done: done);
    }

    _apply(_copy(logs: logs), (db) async {
      if (!done && (note == null || note.isEmpty)) {
        await db.delete(
          _tLogs,
          where: 'habit_id = ? AND day = ?',
          whereArgs: <Object?>[habitId, dayKey],
        );
      } else {
        await db.insert(_tLogs, <String, Object?>{
          'habit_id': habitId,
          'day': dayKey,
          'done': done ? 1 : 0,
          'note': note,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  void saveNote(String habitId, String? note, DateTime day) {
    final key = HabitLogModel.keyFor(habitId, day);
    final existing = _snapshot.logs[key];
    final trimmed = note?.trim();
    final isEmpty = trimmed == null || trimmed.isEmpty;
    if (existing != null &&
        (isEmpty ? !existing.hasNote : existing.note == trimmed)) {
      return;
    }

    final dayKey = Fmt.isoDate(day);
    final done = existing?.done ?? false;
    final logs = Map<String, HabitLogModel>.of(_snapshot.logs);
    if (isEmpty && !done) {
      logs.remove(key);
    } else {
      logs[key] = (existing ?? HabitLogModel(habitId: habitId, date: day))
          .copyWith(note: isEmpty ? null : trimmed, clearNote: isEmpty);
    }

    _apply(_copy(logs: logs), (db) async {
      if (isEmpty && !done) {
        await db.delete(
          _tLogs,
          where: 'habit_id = ? AND day = ?',
          whereArgs: <Object?>[habitId, dayKey],
        );
      } else {
        await db.insert(_tLogs, <String, Object?>{
          'habit_id': habitId,
          'day': dayKey,
          'done': done ? 1 : 0,
          'note': isEmpty ? null : trimmed,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  void setRecovery(DateTime day, bool active) {
    final dayKey = Fmt.isoDate(day);
    final recoveryDays = Set<String>.of(_snapshot.recoveryDays);
    if (active) {
      recoveryDays.add(dayKey);
    } else {
      recoveryDays.remove(dayKey);
    }
    _apply(_copy(recoveryDays: recoveryDays), (db) async {
      if (active) {
        await db.insert(_tDayState, <String, Object?>{
          'day': dayKey,
          'recovery': 1,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        await db.delete(
          _tDayState,
          where: 'day = ?',
          whereArgs: <Object?>[dayKey],
        );
      }
    });
  }

  void addHabit(HabitModel habit) {
    final order = ++_sortOrderHint;
    _apply(
      _copy(habits: <HabitModel>[..._snapshot.habits, habit]),
      (db) => db.insert(_tHabits, _habitToRow(habit, order)),
    );
  }

  void updateHabit(HabitModel habit) {
    final habits = List<HabitModel>.of(_snapshot.habits);
    final index = habits.indexWhere((h) => h.id == habit.id);
    if (index < 0) throw ArgumentError('Unknown habit: ${habit.id}');
    habits[index] = habit;
    _apply(
      _copy(habits: habits),
      (db) => db.update(
        _tHabits,
        _habitToRow(habit, index),
        where: 'id = ?',
        whereArgs: <Object?>[habit.id],
      ),
    );
  }

  void deleteHabit(String habitId) {
    final habits = _snapshot.habits.where((h) => h.id != habitId).toList();
    if (habits.length == _snapshot.habits.length) return;
    final logs = Map<String, HabitLogModel>.of(_snapshot.logs)
      ..removeWhere((_, log) => log.habitId == habitId);
    _apply(_copy(habits: habits, logs: logs), (db) async {
      // Explicit child delete as well, so the behaviour does not depend on
      // SQLite foreign-key enforcement being active.
      await db.delete(
        _tLogs,
        where: 'habit_id = ?',
        whereArgs: <Object?>[habitId],
      );
      await db.delete(_tHabits, where: 'id = ?', whereArgs: <Object?>[habitId]);
    });
  }

  /// Inserts a whole starter pack in one transaction.
  ///
  /// Ids are re-keyed against the habits already stored, so a pack can be
  /// loaded twice without a primary-key clash. Returns the inserted habits.
  List<HabitModel> insertTemplatePack(List<HabitModel> pack) {
    final taken = _snapshot.habits.map((habit) => habit.id).toSet();
    final inserted = <HabitModel>[];
    for (final template in pack) {
      final habit = template.withId(_uniqueId(template.id, taken));
      taken.add(habit.id);
      inserted.add(habit);
    }
    var order = _sortOrderHint;
    final rows = <Map<String, Object?>>[
      for (final habit in inserted) _habitToRow(habit, order++),
    ];
    _sortOrderHint = order;
    _apply(
      _copy(habits: <HabitModel>[..._snapshot.habits, ...inserted]),
      (db) async {
        for (final row in rows) {
          await db.insert(_tHabits, row);
        }
      },
    );
    return inserted;
  }

  /// Sets the nightly evaluation reminder time; clamped to a valid minute.
  void setEvaluationMinute(int minuteOfDay) {
    final clamped = minuteOfDay.clamp(0, 24 * 60 - 1);
    if (clamped == _snapshot.evaluationMinute) return;
    _apply(
      _copy(evaluationMinute: clamped),
      (db) => _putMeta(db, _metaEvaluationMinute, '$clamped'),
    );
  }

  void setReminderMinute(String habitId, int? minuteOfDay) {
    final habits = List<HabitModel>.of(_snapshot.habits);
    final index = habits.indexWhere((h) => h.id == habitId);
    if (index < 0) return;
    habits[index] = minuteOfDay == null
        ? habits[index].copyWith(clearReminder: true)
        : habits[index].copyWith(reminderMinute: minuteOfDay);
    _apply(
      _copy(habits: habits),
      (db) => db.update(
        _tHabits,
        <String, Object?>{'reminder_minute': minuteOfDay},
        where: 'id = ?',
        whereArgs: <Object?>[habitId],
      ),
    );
  }

  /// Pauses or resumes a habit without touching its history.
  void setHabitActive(String habitId, bool active) {
    final habits = List<HabitModel>.of(_snapshot.habits);
    final index = habits.indexWhere((h) => h.id == habitId);
    if (index < 0 || habits[index].isActive == active) return;
    habits[index] = habits[index].copyWith(isActive: active);
    _apply(
      _copy(habits: habits),
      (db) => db.update(
        _tHabits,
        <String, Object?>{'is_active': active ? 1 : 0},
        where: 'id = ?',
        whereArgs: <Object?>[habitId],
      ),
    );
  }

  void setMilestoneTitle(String? title) {
    final normalized = _nonEmpty(title);
    if (normalized == _snapshot.milestoneTitle) return;
    _apply(
      _copy(
        milestoneTitle: normalized,
        clearMilestoneTitle: normalized == null,
      ),
      (db) => _putMeta(db, _metaMilestoneTitle, normalized),
    );
  }

  void setMilestoneDate(DateTime? date) {
    final normalized = date == null
        ? null
        : DateTime(date.year, date.month, date.day);
    if (normalized == _snapshot.milestoneDate) return;
    _apply(
      _copy(milestoneDate: normalized, clearMilestoneDate: normalized == null),
      (db) => _putMeta(
        db,
        _metaMilestoneDate,
        normalized == null ? null : Fmt.isoDate(normalized),
      ),
    );
  }

  void setShowMilestone(bool show) {
    if (show == _snapshot.showMilestone) return;
    _apply(
      _copy(showMilestone: show),
      (db) => _putMeta(db, _metaMilestoneShow, show ? '1' : '0'),
    );
  }

  /// Empties the database. `'Adatan v2` has no seed protocol, so a reset leaves
  /// the user at the empty state with the default settings.
  void resetAll() {
    _sortOrderHint = 0;
    _apply(
      DatabaseSnapshot(
        habits: const <HabitModel>[],
        logs: const <String, HabitLogModel>{},
        recoveryDays: const <String>{},
        todayKey: _snapshot.todayKey,
        evaluationMinute: defaultEvaluationMinute,
      ),
      (db) async {
        await db.delete(_tLogs);
        await db.delete(_tDayState);
        await db.delete(_tHabits);
        await db.delete(_tMeta);
      },
    );
  }

  // -------------------------------------------------------------- backup
  /// Portable plain-JSON payload: habits, logs, recovery days and settings.
  Map<String, Object?> exportBackup() => <String, Object?>{
    'format': adatanBackupFormat,
    'version': adatanBackupVersion,
    'exported_at': DateTime.now().toIso8601String(),
    'habits': <Map<String, Object?>>[
      for (final habit in _snapshot.habits) habit.toMap(),
    ],
    'logs': <Map<String, Object?>>[
      for (final log in _sortedLogs()) log.toMap(),
    ],
    'recovery_days': _snapshot.recoveryDays.toList()..sort(),
    'settings': <String, Object?>{
      'evaluation_minute': _snapshot.evaluationMinute,
      'milestone_title': _snapshot.milestoneTitle,
      'milestone_date': _snapshot.milestoneDate == null
          ? null
          : Fmt.isoDate(_snapshot.milestoneDate!),
      'show_milestone': _snapshot.showMilestone,
    },
  };

  /// Pretty-printed JSON of [exportBackup].
  String exportBackupJson() =>
      const JsonEncoder.withIndent('  ').convert(exportBackup());

  List<HabitLogModel> _sortedLogs() {
    final logs = _snapshot.logs.values.toList()
      ..sort((a, b) {
        final byDay = a.date.compareTo(b.date);
        if (byDay != 0) return byDay;
        return a.habitId.compareTo(b.habitId);
      });
    return logs;
  }

  /// Replaces all local data with [payload], inside one transaction.
  ///
  /// Throws [FormatException] when the payload is not an `'Adatan` backup.
  Future<void> importBackup(Map<String, Object?> payload) async {
    final next = _parseBackup(payload);
    final db = _database;
    if (db == null) {
      _snapshot = next;
      return;
    }
    final todayKey = _snapshot.todayKey;
    final write = _writeQueue.then((_) async {
      await db.transaction((txn) async {
        await txn.delete(_tLogs);
        await txn.delete(_tDayState);
        await txn.delete(_tHabits);
        await txn.delete(_tMeta);
        for (var i = 0; i < next.habits.length; i++) {
          await txn.insert(_tHabits, _habitToRow(next.habits[i], i));
        }
        for (final log in next.logs.values) {
          await txn.insert(_tLogs, <String, Object?>{
            'habit_id': log.habitId,
            'day': Fmt.isoDate(log.date),
            'done': log.done ? 1 : 0,
            'note': log.note,
          });
        }
        for (final day in next.recoveryDays) {
          await txn.insert(_tDayState, <String, Object?>{
            'day': day,
            'recovery': 1,
          });
        }
        await _putMeta(txn, _metaEvaluationMinute, '${next.evaluationMinute}');
        await _putMeta(txn, _metaMilestoneTitle, next.milestoneTitle);
        await _putMeta(
          txn,
          _metaMilestoneDate,
          next.milestoneDate == null ? null : Fmt.isoDate(next.milestoneDate!),
        );
        await _putMeta(txn, _metaMilestoneShow, next.showMilestone ? '1' : '0');
      });
    });
    // Keep the queue alive whatever happens, and surface the failure to the
    // caller that awaited the import.
    _writeQueue = write.catchError((Object error, StackTrace stack) {
      assert(() {
        debugPrint('Adatan: import failed: $error\n$stack');
        return true;
      }());
    });
    await write;
    _snapshot = DatabaseSnapshot(
      habits: next.habits,
      logs: next.logs,
      recoveryDays: next.recoveryDays,
      todayKey: todayKey,
      evaluationMinute: next.evaluationMinute,
      milestoneTitle: next.milestoneTitle,
      milestoneDate: next.milestoneDate,
      showMilestone: next.showMilestone,
    );
  }

  DatabaseSnapshot _parseBackup(Map<String, Object?> payload) {
    if (payload['format'] != adatanBackupFormat) {
      throw const FormatException('Bukan berkas backup \'Adatan.');
    }
    final rawHabits = payload['habits'];
    if (rawHabits is! List) {
      throw const FormatException('Backup tidak memuat daftar habit.');
    }
    final habits = <HabitModel>[];
    for (final entry in rawHabits) {
      if (entry is! Map) continue;
      habits.add(HabitModel.fromMap(Map<String, Object?>.from(entry)));
    }

    final logs = <String, HabitLogModel>{};
    final rawLogs = payload['logs'];
    if (rawLogs is List) {
      for (final entry in rawLogs) {
        if (entry is! Map) continue;
        final log = HabitLogModel.fromMap(Map<String, Object?>.from(entry));
        if (log.habitId.isEmpty) continue;
        logs[log.key] = log;
      }
    }

    final recoveryDays = <String>{};
    final rawRecovery = payload['recovery_days'];
    if (rawRecovery is List) {
      for (final entry in rawRecovery) {
        if (entry is String && Fmt.parseIsoDate(entry) != null) {
          recoveryDays.add(entry);
        }
      }
    }

    final settings = payload['settings'];
    final settingsMap = settings is Map
        ? Map<String, Object?>.from(settings)
        : const <String, Object?>{};
    final minute =
        (settingsMap['evaluation_minute'] as num?)?.toInt() ??
        defaultEvaluationMinute;
    final title = settingsMap['milestone_title'];
    final date = settingsMap['milestone_date'];
    final show = settingsMap['show_milestone'];

    return DatabaseSnapshot(
      habits: habits,
      logs: logs,
      recoveryDays: recoveryDays,
      todayKey: _snapshot.todayKey,
      evaluationMinute: minute.clamp(0, 24 * 60 - 1),
      milestoneTitle: _nonEmpty(title is String ? title : null),
      milestoneDate: date is String ? Fmt.parseIsoDate(date) : null,
      showMilestone: show is bool ? show : true,
    );
  }

  // ----------------------------------------------------------- derivations
  bool isDone(String habitId, DateTime day) => _snapshot.isDone(habitId, day);

  /// Habits applicable to [day].
  ///
  /// Applicability is the weekday itself plus the activation switch, and there
  /// is deliberately no `created_at` filter, so a habit defined today can still
  /// be logged on any earlier date.
  List<HabitModel> habitsFor(DateTime day) => _snapshot.habits
      .where((habit) => habit.isActive && habit.isScheduledOn(day))
      .toList()
    ..sort(HabitModel.compare);

  /// Every stored habit, paused ones included. `ManageHabitsScreen` needs them.
  List<HabitModel> get allHabits => List<HabitModel>.unmodifiable(
    _snapshot.habits,
  );

  Map<TimeBlock, List<HabitModel>> groupedFor(DateTime day) {
    final grouped = <TimeBlock, List<HabitModel>>{};
    for (final habit in habitsFor(day)) {
      grouped.putIfAbsent(habit.block, () => <HabitModel>[]).add(habit);
    }
    return grouped;
  }

  DaySnapshot snapshotFor(DateTime day) {
    final applicable = habitsFor(day);
    final done = applicable.where((h) => isDone(h.id, day)).length;
    return DaySnapshot(
      date: day,
      done: done,
      total: applicable.length,
      recoveryActive: _snapshot.recoveryDays.contains(Fmt.isoDate(day)),
    );
  }

  int get currentStreak {
    final today = _todayDate;
    var streak = 0;
    final todaySnapshot = snapshotFor(today);
    if (todaySnapshot.hasData && todaySnapshot.readiness >= 0.4) streak++;
    var cursor = today.subtract(const Duration(days: 1));
    for (var i = 0; i < 400; i++) {
      final day = snapshotFor(cursor);
      if (!day.hasData) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      if (day.readiness < 0.4) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Mean readiness over days in [anchor]'s month that actually have a log.
  ///
  /// Days with no entry are excluded rather than counted as 0%, so an
  /// unfinished month is not punished for days that have not happened.
  double ratioForMonth(DateTime anchor) {
    final loggedDays = <int>{};
    for (final log in _snapshot.logs.values) {
      if (log.date.year == anchor.year && log.date.month == anchor.month) {
        loggedDays.add(log.date.day);
      }
    }
    if (loggedDays.isEmpty) return 0;

    var sum = 0.0;
    var counted = 0;
    for (final day in daysOfMonth(anchor)) {
      if (!loggedDays.contains(day.day)) continue;
      final snapshot = snapshotFor(day);
      if (!snapshot.hasData) continue;
      sum += snapshot.readiness;
      counted++;
    }
    return counted == 0 ? 0 : sum / counted;
  }

  int completedDaysForMonth(DateTime anchor) =>
      daysOfMonth(anchor).where((day) => snapshotFor(day).done > 0).length;

  int elapsedDaysForMonth(DateTime anchor) =>
      daysOfMonth(anchor).where((day) => !day.isAfter(_todayDate)).length;

  List<DateTime> daysOfMonth(DateTime anchor) {
    final first = DateTime(anchor.year, anchor.month, 1);
    final next = DateTime(anchor.year, anchor.month + 1, 1);
    return List<DateTime>.generate(
      next.difference(first).inDays,
      (i) => DateTime(anchor.year, anchor.month, i + 1),
    );
  }

  /// Weekday weak-spot aggregation for the History insight card.
  ///
  /// The denominator counts habit *slots* scheduled on each weekday across the
  /// analysis window, so a lightly-used weekday cannot look strong off a single
  /// perfect day. The window ends today and starts at the first logged day,
  /// capped at [windowDays] — days before the user logged anything are not
  /// counted as failures.
  List<WeekdayStat> getWeekdayCompletionStats({
    required DateTime today,
    int windowDays = 84,
  }) {
    final end = DateTime(today.year, today.month, today.day);
    final cap = end.subtract(Duration(days: windowDays - 1));

    final completedByDay = <String, int>{};
    DateTime? earliest;
    for (final log in _snapshot.logs.values) {
      if (earliest == null || log.date.isBefore(earliest)) earliest = log.date;
      if (!log.done) continue;
      completedByDay.update(
        Fmt.isoDate(log.date),
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }

    var start = cap;
    if (earliest != null && earliest.isAfter(cap)) start = earliest;
    if (start.isAfter(end)) return _emptyWeekdayStats();

    final scheduled = <int, int>{for (final w in WeekdayStat.allWeekdays) w: 0};
    final completed = <int, int>{for (final w in WeekdayStat.allWeekdays) w: 0};
    final activeDays = <int, int>{for (final w in WeekdayStat.allWeekdays) w: 0};

    for (
      var day = start;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    ) {
      final weekday = day.weekday;
      final slots = _snapshot.habits
          .where((habit) => habit.isActive && habit.isScheduledOn(day))
          .length;
      if (slots == 0) continue;
      scheduled[weekday] = scheduled[weekday]! + slots;
      final done = completedByDay[Fmt.isoDate(day)] ?? 0;
      final clamped = done > slots ? slots : done;
      completed[weekday] = completed[weekday]! + clamped;
      if (clamped > 0) activeDays[weekday] = activeDays[weekday]! + 1;
    }

    return <WeekdayStat>[
      for (final weekday in WeekdayStat.allWeekdays)
        WeekdayStat(
          weekday: weekday,
          scheduledSlots: scheduled[weekday]!,
          completedSlots: completed[weekday]!,
          activeDays: activeDays[weekday]!,
        ),
    ];
  }

  List<WeekdayStat> _emptyWeekdayStats() => <WeekdayStat>[
    for (final weekday in WeekdayStat.allWeekdays)
      WeekdayStat(
        weekday: weekday,
        scheduledSlots: 0,
        completedSlots: 0,
        activeDays: 0,
      ),
  ];

  DateTime get _todayDate =>
      Fmt.parseIsoDate(_snapshot.todayKey) ?? DateTime.now();

  /// `base`, or `base_2`, `base_3`, … when [taken] already holds it.
  static String _uniqueId(String base, Set<String> taken) {
    final stem = base.trim().isEmpty ? 'habit' : base.trim();
    if (!taken.contains(stem)) return stem;
    var suffix = 2;
    while (taken.contains('${stem}_$suffix')) {
      suffix++;
    }
    return '${stem}_$suffix';
  }
}
