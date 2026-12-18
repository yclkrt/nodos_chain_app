import 'dart:async';

import 'package:nodos_chain_app/core/database/app_database.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_completion_model.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';
import 'package:nodos_chain_app/features/habits/data/repositories/habit_repository.dart';

/// [HabitRepository] arayüzünün SQLite implementasyonu.
///
/// Her yazma işleminde [StreamController] üzerinden yayın yaparak Riverpod
/// akışlarının ([watchHabits], [watchAllCompletions] vb.) güncel kalmasını sağlar.
class HabitRepositoryImpl implements HabitRepository {
  HabitRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  final StreamController<void> _habitChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _completionChanges =
      StreamController<void>.broadcast();

  void _notifyHabitChanges() {
    if (!_habitChanges.isClosed) _habitChanges.add(null);
  }

  void _notifyCompletionChanges() {
    if (!_completionChanges.isClosed) _completionChanges.add(null);
  }

  @override
  Future<List<Habit>> getHabits({bool includeInactive = false}) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'habits',
      where: includeInactive ? null : 'is_active = ?',
      whereArgs: includeInactive ? null : [1],
      orderBy: 'created_date DESC',
    );
    return maps.map(Habit.fromMap).toList();
  }

  @override
  Future<Habit?> getHabitById(int id) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'habits',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Habit.fromMap(maps.first);
  }

  @override
  Future<int> insertHabit(Habit habit) async {
    final db = await _appDatabase.database;
    final data = habit.toMap()..remove('id');
    final id = await db.insert('habits', data);
    _notifyHabitChanges();
    return id;
  }

  @override
  Future<int> updateHabit(Habit habit) async {
    final db = await _appDatabase.database;
    final count = await db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
    _notifyHabitChanges();
    return count;
  }

  @override
  Future<int> deleteHabit(int id) async {
    final db = await _appDatabase.database;
    // PRAGMA foreign_keys = ON sayesinde cascade silme çalışır;
    // yine de tamamlamaları açıkça temizleyip her iki akışı bilgilendiriyoruz.
    await db.delete(
      'habit_completions',
      where: 'habit_id = ?',
      whereArgs: [id],
    );
    final count = await db.delete('habits', where: 'id = ?', whereArgs: [id]);
    _notifyHabitChanges();
    _notifyCompletionChanges();
    return count;
  }

  @override
  Future<List<HabitCompletion>> getAllCompletions() async {
    final db = await _appDatabase.database;
    final maps = await db.query('habit_completions', orderBy: 'date DESC');
    return maps.map(HabitCompletion.fromMap).toList();
  }

  @override
  Future<List<HabitCompletion>> getCompletionsForHabit(int habitId) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'habit_completions',
      where: 'habit_id = ?',
      whereArgs: [habitId],
      orderBy: 'date DESC',
    );
    return maps.map(HabitCompletion.fromMap).toList();
  }

  @override
  Future<List<HabitCompletion>> getCompletionsByDate(DateTime date) async {
    final db = await _appDatabase.database;
    final dateKey = HabitCompletion.formatDateKey(date);
    final maps = await db.query(
      'habit_completions',
      where: 'date = ?',
      whereArgs: [dateKey],
    );
    return maps.map(HabitCompletion.fromMap).toList();
  }

  @override
  Future<HabitCompletion?> getCompletion(int habitId, DateTime date) async {
    final db = await _appDatabase.database;
    final dateKey = HabitCompletion.formatDateKey(date);
    final maps = await db.query(
      'habit_completions',
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, dateKey],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return HabitCompletion.fromMap(maps.first);
  }

  @override
  Future<int> upsertCompletion(HabitCompletion completion) async {
    final db = await _appDatabase.database;
    final normalizedDate = HabitCompletion.normalizeDate(completion.date);
    final existing = await getCompletion(completion.habitId, normalizedDate);

    int result;
    if (existing != null && existing.id != null) {
      final updated = completion.copyWith(
        id: existing.id,
        date: normalizedDate,
      );
      result = await db.update(
        'habit_completions',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    } else {
      final data = completion.copyWith(date: normalizedDate).toMap()
        ..remove('id');
      result = await db.insert('habit_completions', data);
    }

    _notifyCompletionChanges();
    return result;
  }

  @override
  Future<void> toggleCompletion(int habitId, DateTime date) async {
    final existing = await getCompletion(habitId, date);
    if (existing != null && existing.completed) {
      await deleteCompletion(habitId, date);
    } else {
      await upsertCompletion(
        HabitCompletion(
          habitId: habitId,
          date: HabitCompletion.normalizeDate(date),
          completed: true,
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  @override
  Future<int> deleteCompletion(int habitId, DateTime date) async {
    final db = await _appDatabase.database;
    final dateKey = HabitCompletion.formatDateKey(date);
    final count = await db.delete(
      'habit_completions',
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, dateKey],
    );
    _notifyCompletionChanges();
    return count;
  }

  @override
  Stream<List<Habit>> watchHabits() async* {
    yield await getHabits();
    await for (final _ in _habitChanges.stream) {
      yield await getHabits();
    }
  }

  @override
  Stream<List<HabitCompletion>> watchAllCompletions() async* {
    yield await getAllCompletions();
    await for (final _ in _completionChanges.stream) {
      yield await getAllCompletions();
    }
  }

  @override
  Stream<List<HabitCompletion>> watchCompletionsForHabit(int habitId) async* {
    yield await getCompletionsForHabit(habitId);
    await for (final _ in _completionChanges.stream) {
      yield await getCompletionsForHabit(habitId);
    }
  }

  @override
  void dispose() {
    _habitChanges.close();
    _completionChanges.close();
  }
}
