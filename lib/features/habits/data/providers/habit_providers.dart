import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nodos_chain_app/core/database/database_provider.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_completion_model.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';
import 'package:nodos_chain_app/features/habits/data/repositories/habit_repository.dart';
import 'package:nodos_chain_app/features/habits/data/repositories/habit_repository_impl.dart';

/// [HabitRepository] sağlayıcısı. Tüm veri erişimi bu repository üzerinden akar.
final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  final appDb = ref.watch(databaseProvider);
  final repo = HabitRepositoryImpl(appDb);
  ref.onDispose(repo.dispose);
  return repo;
});

/// Tüm aktif alışkanlıkların reaktif akışı.
/// Veritabanındaki her ekleme / güncelleme / silme işleminde UI otomatik güncellenir.
final habitsProvider = StreamProvider<List<Habit>>((ref) {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.watchHabits();
});

/// Tüm tamamlama kayıtlarının reaktif akışı.
final allCompletionsProvider = StreamProvider<List<HabitCompletion>>((ref) {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.watchAllCompletions();
});

/// Belirli bir alışkanlığın tamamlama geçmişi akışı.
final habitCompletionsProvider =
    StreamProvider.family<List<HabitCompletion>, int>((ref, habitId) {
      final repo = ref.watch(habitRepositoryProvider);
      return repo.watchCompletionsForHabit(habitId);
    });

/// Anasayfa takvim şeridinde seçili tarihi tutan Riverpod Notifier.
class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    return HabitCompletion.normalizeDate(DateTime.now());
  }

  void selectDate(DateTime date) {
    state = HabitCompletion.normalizeDate(date);
  }
}

final selectedDateProvider = NotifierProvider<SelectedDateNotifier, DateTime>(
  SelectedDateNotifier.new,
);

/// Bir alışkanlığın güncel zincir durumu.
enum ChainStatus {
  /// Hedef gün sayısına ulaşıldı ve zincir korundu.
  completedGoal,

  /// Zincir aktif olarak devam ediyor.
  active,

  /// Bugün oluşturuldu / henüz geçmiş bir gün kaçırılmadı.
  pending,

  /// En az bir geçmiş gün yapılmadı — zincir kırıldı.
  broken,
}

/// Habit başına hesaplanmış zincir (streak) istatistikleri.
class HabitProgressStats {
  const HabitProgressStats({
    required this.habitId,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalCompletions,
    required this.missedDaysCount,
    required this.lastMissedDate,
    required this.isBroken,
    required this.status,
    required this.completedDateKeys,
    required this.createdDate,
  });

  final int habitId;
  final int currentStreak;
  final int longestStreak;
  final int totalCompletions;

  /// Alışkanlığın oluşturulduğu günden düne kadar kaçırılan toplam gün sayısı.
  final int missedDaysCount;

  /// En son kaçırılan gün (varsa).
  final DateTime? lastMissedDate;

  /// En az bir gün yapılmadığı için zincirin şu anda kırık olup olmadığı.
  final bool isBroken;

  final ChainStatus status;
  final Set<String> completedDateKeys;
  final DateTime createdDate;

  bool isCompletedOn(DateTime date) {
    return completedDateKeys.contains(HabitCompletion.formatDateKey(date));
  }

  /// Verilen gün alışkanlık oluşturulduktan sonra ve bugünden önce kaçırıldıysa `true` döner.
  bool isMissedOn(DateTime date, {DateTime? reference}) {
    final normalized = HabitCompletion.normalizeDate(date);
    final created = HabitCompletion.normalizeDate(createdDate);
    final today = HabitCompletion.normalizeDate(reference ?? DateTime.now());
    if (normalized.isBefore(created) || !normalized.isBefore(today)) {
      return false;
    }
    return !isCompletedOn(normalized);
  }

  /// Verilen [endDate] tarihine kadar (dahil) son [days] günün tamamlama durumunu döndürür.
  List<bool> recentDaysStatus(DateTime endDate, {int days = 5}) {
    final normalizedEnd = HabitCompletion.normalizeDate(endDate);
    return List.generate(days, (index) {
      final offset = (days - 1) - index;
      final d = DateTime(
        normalizedEnd.year,
        normalizedEnd.month,
        normalizedEnd.day - offset,
      );
      return isCompletedOn(d);
    });
  }

  /// Verilen [endDate] tarihine kadar (dahil) son [days] günün tarih listesini döndürür.
  List<DateTime> recentDates(DateTime endDate, {int days = 5}) {
    final normalizedEnd = HabitCompletion.normalizeDate(endDate);
    return List.generate(days, (index) {
      final offset = (days - 1) - index;
      return DateTime(
        normalizedEnd.year,
        normalizedEnd.month,
        normalizedEnd.day - offset,
      );
    });
  }
}

/// Raporlar ve profil ekranları için günlük aktivite noktası.
class DailyActivityPoint {
  const DailyActivityPoint({
    required this.date,
    required this.label,
    required this.ratio,
    required this.completedCount,
    required this.totalCount,
    required this.isToday,
  });

  final DateTime date;
  final String label;
  final double ratio;
  final int completedCount;
  final int totalCount;
  final bool isToday;
}

/// Başarı rozeti modeli.
class ChainBadge {
  const ChainBadge({
    required this.title,
    required this.description,
    required this.icon,
    required this.targetDays,
    required this.bestStreak,
  });

  final String title;
  final String description;
  final String icon;
  final int targetDays;
  final int bestStreak;

  bool get isEarned => bestStreak >= targetDays;

  String? get progressText {
    if (isEarned) return null;
    final pct = ((bestStreak / targetDays).clamp(0.0, 1.0) * 100).toInt();
    return '$bestStreak / $targetDays gün (%$pct)';
  }
}

/// Uygulama geneli özet istatistik modeli (SQLite verisinden hesaplanır).
class OverallStats {
  const OverallStats({
    required this.activeHabitCount,
    required this.brokenHabitCount,
    required this.bestCurrentStreak,
    required this.longestStreak,
    required this.longestStreakHabitName,
    required this.totalCompletedRings,
    required this.completionRate30Days,
    required this.weeklyAverageRate,
    required this.weeklyActivity,
    required this.badges,
    required this.level,
  });

  final int activeHabitCount;
  final int brokenHabitCount;
  final int bestCurrentStreak;
  final int longestStreak;
  final String longestStreakHabitName;
  final int totalCompletedRings;
  final double completionRate30Days;
  final double weeklyAverageRate;
  final List<DailyActivityPoint> weeklyActivity;
  final List<ChainBadge> badges;
  final int level;

  static const empty = OverallStats(
    activeHabitCount: 0,
    brokenHabitCount: 0,
    bestCurrentStreak: 0,
    longestStreak: 0,
    longestStreakHabitName: 'Henüz yok',
    totalCompletedRings: 0,
    completionRate30Days: 0,
    weeklyAverageRate: 0,
    weeklyActivity: [],
    badges: [],
    level: 1,
  );
}

/// Tarih bazlı zincir hesaplama yardımcıları.
class HabitChainCalculator {
  HabitChainCalculator._();

  static const Map<int, String> weekdayShortTr = {
    DateTime.monday: 'Pzt',
    DateTime.tuesday: 'Sal',
    DateTime.wednesday: 'Çar',
    DateTime.thursday: 'Per',
    DateTime.friday: 'Cum',
    DateTime.saturday: 'Cmt',
    DateTime.sunday: 'Paz',
  };

  /// Ardışık güncel zinciri hesaplar.
  /// Bugün henüz işaretlenmediyse dünden geriye doğru sayarak aktif seriyi korur.
  static int currentStreak(Set<String> completedKeys, {DateTime? reference}) {
    if (completedKeys.isEmpty) return 0;

    final refDate = HabitCompletion.normalizeDate(reference ?? DateTime.now());
    DateTime cursor = refDate;

    if (!completedKeys.contains(HabitCompletion.formatDateKey(cursor))) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      if (!completedKeys.contains(HabitCompletion.formatDateKey(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (completedKeys.contains(HabitCompletion.formatDateKey(cursor))) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  /// Tüm geçmişteki en uzun ardışık zinciri hesaplar.
  static int longestStreak(Set<String> completedKeys) {
    if (completedKeys.isEmpty) return 0;

    final dates = completedKeys.map(DateTime.parse).toList()..sort();
    var best = 1;
    var run = 1;

    for (var i = 1; i < dates.length; i++) {
      final prev = DateTime.utc(
        dates[i - 1].year,
        dates[i - 1].month,
        dates[i - 1].day,
      );
      final curr = DateTime.utc(dates[i].year, dates[i].month, dates[i].day);
      final diff = curr.difference(prev).inDays;
      if (diff == 1) {
        run++;
        if (run > best) best = run;
      } else if (diff > 1) {
        run = 1;
      }
    }
    return best;
  }
  /// Alışkanlığın oluşturulduğu günden düne kadar kaçırılan tüm günleri döndürür.
  /// Bugün henüz bitmediği için kaçırılmış sayılmaz.
  static List<DateTime> missedDates({
    required Set<String> completedKeys,
    required DateTime createdDate,
    DateTime? reference,
  }) {
    final start = HabitCompletion.normalizeDate(createdDate);
    final today = HabitCompletion.normalizeDate(reference ?? DateTime.now());
    final missed = <DateTime>[];

    var cursor = start;
    while (cursor.isBefore(today)) {
      if (!completedKeys.contains(HabitCompletion.formatDateKey(cursor))) {
        missed.add(cursor);
      }
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }
    return missed;
  }

  /// Katı "Zinciri Kırma" kuralına göre zincirin şu anda kırık olup olmadığını döndürür.
  ///
  /// - Bugün tamamlandıysa kullanıcı yeni bir zincir başlatmış sayılır (`false`).
  /// - Dün (veya alışkanlık oluşturulduktan sonra herhangi bir geçmiş gün)
  ///   yapılmadıysa ve bugün de henüz tamamlanmadıysa zincir **kırılmıştır** (`true`).
  static bool isChainBroken({
    required Set<String> completedKeys,
    required DateTime createdDate,
    DateTime? reference,
  }) {
    final today = HabitCompletion.normalizeDate(reference ?? DateTime.now());
    final start = HabitCompletion.normalizeDate(createdDate);

    // Bugün tamamlandıysa yeni zincir (en az 1 gün) aktif demektir.
    if (completedKeys.contains(HabitCompletion.formatDateKey(today))) {
      return false;
    }

    // Alışkanlık bugün oluşturulduysa henüz kaçırılmış gün yoktur.
    if (!start.isBefore(today)) {
      return false;
    }

    // Dün yapılmadıysa (1 gün bile aksadıysa) zincir kırılmış sayılır.
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    return !completedKeys.contains(HabitCompletion.formatDateKey(yesterday));
  }

  /// Zincir durumunu hesaplar.
  static ChainStatus resolveStatus({
    required int currentStreak,
    required int targetDays,
    required bool isBroken,
  }) {
    if (currentStreak >= targetDays && targetDays > 0) {
      return ChainStatus.completedGoal;
    }
    if (isBroken) return ChainStatus.broken;
    if (currentStreak > 0) return ChainStatus.active;
    return ChainStatus.pending;
  }
}

/// Her habitId için tamamlanmış tarih anahtarlarını gruplayan önbellek provider.
final completionsByHabitProvider = Provider<Map<int, Set<String>>>((ref) {
  final completions = ref.watch(allCompletionsProvider).asData?.value ?? [];
  final grouped = <int, Set<String>>{};

  for (final item in completions) {
    if (!item.completed) continue;
    grouped.putIfAbsent(item.habitId, () => <String>{}).add(item.dateKey);
  }
  return grouped;
});

/// Tek bir alışkanlığın güncel zincir, kırılma durumu ve tarih bazlı istatistiklerini döndürür.
final habitProgressStatsProvider = Provider.family<HabitProgressStats, int>((
  ref,
  habitId,
) {
  final grouped = ref.watch(completionsByHabitProvider);
  final completedKeys = grouped[habitId] ?? const <String>{};
  final habits = ref.watch(habitsProvider).asData?.value ?? [];
  Habit? habit;
  for (final h in habits) {
    if (h.id == habitId) {
      habit = h;
      break;
    }
  }

  final today = HabitCompletion.normalizeDate(DateTime.now());
  final createdDate = habit?.createdDate ?? today;
  final targetDays = habit?.targetDays ?? 30;
  final streak = HabitChainCalculator.currentStreak(
    completedKeys,
    reference: today,
  );
  final longest = HabitChainCalculator.longestStreak(completedKeys);
  final missed = HabitChainCalculator.missedDates(
    completedKeys: completedKeys,
    createdDate: createdDate,
    reference: today,
  );
  final broken = HabitChainCalculator.isChainBroken(
    completedKeys: completedKeys,
    createdDate: createdDate,
    reference: today,
  );

  return HabitProgressStats(
    habitId: habitId,
    currentStreak: streak,
    longestStreak: longest,
    totalCompletions: completedKeys.length,
    missedDaysCount: missed.length,
    lastMissedDate: missed.isNotEmpty ? missed.last : null,
    isBroken: broken,
    status: HabitChainCalculator.resolveStatus(
      currentStreak: streak,
      targetDays: targetDays,
      isBroken: broken,
    ),
    completedDateKeys: completedKeys,
    createdDate: HabitCompletion.normalizeDate(createdDate),
  );
});

/// Tüm aktif alışkanlıklar ve tamamlamalar üzerinden genel rapor verilerini hesaplar.
final overallStatsProvider = Provider<OverallStats>((ref) {
  final habits = ref.watch(habitsProvider).asData?.value ?? [];
  final grouped = ref.watch(completionsByHabitProvider);

  final activeHabits = habits.where((h) => h.isActive).toList();
  final today = HabitCompletion.normalizeDate(DateTime.now());

  var brokenHabitCount = 0;
  var bestCurrentStreak = 0;
  var longestStreak = 0;
  var longestStreakHabitName = 'Henüz yok';
  var totalCompletedRings = 0;

  for (final habit in activeHabits) {
    final id = habit.id;
    if (id == null) continue;
    final keys = grouped[id] ?? const <String>{};
    totalCompletedRings += keys.length;

    final isBroken = HabitChainCalculator.isChainBroken(
      completedKeys: keys,
      createdDate: habit.createdDate,
      reference: today,
    );
    if (isBroken) brokenHabitCount++;

    final current = HabitChainCalculator.currentStreak(keys, reference: today);
    if (current > bestCurrentStreak) bestCurrentStreak = current;

    final longest = HabitChainCalculator.longestStreak(keys);
    if (longest > longestStreak) {
      longestStreak = longest;
      longestStreakHabitName = habit.name;
    }
  }

  // Son 7 günün gerçek aktivite verileri
  final weeklyActivity = List.generate(7, (index) {
    final offset = 6 - index;
    final date = DateTime(today.year, today.month, today.day - offset);
    final key = HabitCompletion.formatDateKey(date);
    final total = activeHabits.length;

    var completed = 0;
    for (final habit in activeHabits) {
      final id = habit.id;
      if (id != null && (grouped[id]?.contains(key) ?? false)) {
        completed++;
      }
    }

    return DailyActivityPoint(
      date: date,
      label: HabitChainCalculator.weekdayShortTr[date.weekday] ?? '',
      ratio: total > 0 ? completed / total : 0.0,
      completedCount: completed,
      totalCount: total,
      isToday: offset == 0,
    );
  });

  final weeklyAverageRate = weeklyActivity.isEmpty
      ? 0.0
      : weeklyActivity.fold<double>(0.0, (sum, p) => sum + p.ratio) /
            weeklyActivity.length;

  // Son 30 günün tamamlama oranı
  var possible30 = 0;
  var completed30 = 0;
  for (final habit in activeHabits) {
    final id = habit.id;
    if (id == null) continue;
    final created = HabitCompletion.normalizeDate(habit.createdDate);
    final keys = grouped[id] ?? const <String>{};

    for (var offset = 0; offset < 30; offset++) {
      final date = DateTime(today.year, today.month, today.day - offset);
      if (date.isBefore(created)) continue;
      possible30++;
      if (keys.contains(HabitCompletion.formatDateKey(date))) {
        completed30++;
      }
    }
  }
  final completionRate30Days = possible30 > 0
      ? completed30 / possible30
      : 0.0;

  final badges = [
    ChainBadge(
      title: 'İlk Halka (3 Gün)',
      description: 'İlk alışkanlık zincirini 3 gün sürdür.',
      icon: '🥉',
      targetDays: 3,
      bestStreak: longestStreak,
    ),
    ChainBadge(
      title: 'Kırılmaz İrade (7 Gün)',
      description: '7 gün üst üste hiç zincir koparma.',
      icon: '⚡',
      targetDays: 7,
      bestStreak: longestStreak,
    ),
    ChainBadge(
      title: 'Zincir Mimarı (21 Gün)',
      description: '21 günlük alışkanlık kazanım döngüsü.',
      icon: '🏆',
      targetDays: 21,
      bestStreak: longestStreak,
    ),
  ];

  // Her 10 tamamlanan halkada +1 seviye (minimum seviye 1)
  final level = 1 + (totalCompletedRings ~/ 10);

  return OverallStats(
    activeHabitCount: activeHabits.length,
    brokenHabitCount: brokenHabitCount,
    bestCurrentStreak: bestCurrentStreak,
    longestStreak: longestStreak,
    longestStreakHabitName: longestStreakHabitName,
    totalCompletedRings: totalCompletedRings,
    completionRate30Days: completionRate30Days,
    weeklyAverageRate: weeklyAverageRate,
    weeklyActivity: weeklyActivity,
    badges: badges,
    level: level,
  );
});
