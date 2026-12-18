import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_completion_model.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';
import 'package:nodos_chain_app/features/habits/data/providers/habit_providers.dart';

/// Home ekranı için tip güvenli özet durum modeli.
class HomeSummary {
  const HomeSummary({
    required this.activeHabits,
    required this.completedHabitIds,
    required this.bestCurrentStreak,
  });

  final List<Habit> activeHabits;
  final Set<int> completedHabitIds;
  final int bestCurrentStreak;

  int get totalCount => activeHabits.length;
  int get completedCount => completedHabitIds.length;
  double get progress => totalCount > 0 ? completedCount / totalCount : 0.0;
}

/// Home ekranında gösterilecek aktif alışkanlık listesini döndürür.
final activeHabitsProvider = Provider<List<Habit>>((ref) {
  final habits = ref.watch(habitsProvider).asData?.value ?? [];
  return habits.where((h) => h.isActive).toList();
});

/// Bugünkü aktif alışkanlık sayısını döndürür.
final activeHabitCountProvider = Provider<int>((ref) {
  return ref.watch(activeHabitsProvider).length;
});

/// Seçili tarihe göre Home ekranı özet istatistiklerini hesaplar.
final homeSummaryProvider = Provider<HomeSummary>((ref) {
  final activeHabits = ref.watch(activeHabitsProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final selectedKey = HabitCompletion.formatDateKey(selectedDate);
  final grouped = ref.watch(completionsByHabitProvider);

  final completedIds = <int>{};
  var bestStreak = 0;

  for (final habit in activeHabits) {
    final id = habit.id;
    if (id == null) continue;
    final keys = grouped[id] ?? const <String>{};
    if (keys.contains(selectedKey)) {
      completedIds.add(id);
    }
    final streak = HabitChainCalculator.currentStreak(keys);
    if (streak > bestStreak) bestStreak = streak;
  }

  return HomeSummary(
    activeHabits: activeHabits,
    completedHabitIds: completedIds,
    bestCurrentStreak: bestStreak,
  );
});
