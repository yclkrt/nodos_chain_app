import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nodos_chain_app/core/theme/app_colors.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_completion_model.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';
import 'package:nodos_chain_app/features/habits/data/providers/habit_providers.dart';
import 'package:nodos_chain_app/features/home/data/providers/home_providers.dart';
import 'package:nodos_chain_app/widgets/common/custom_bottom_nav_bar.dart';
import 'package:nodos_chain_app/widgets/common/nodos_logo.dart';

/// Modern Ana Ekran: Günlük zincir takibi, haftalık takvim şeridi ve interaktif halkalar.
/// Veriler SQLite üzerinden Riverpod ile yönetilir.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final habitsState = ref.watch(habitsProvider);
    final summary = ref.watch(homeSummaryProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final today = HabitCompletion.normalizeDate(DateTime.now());
    final selectedKey = HabitCompletion.formatDateKey(selectedDate);
    final todayKey = HabitCompletion.formatDateKey(today);

    final weekDays = List.generate(7, (index) {
      final offset = 6 - index;
      final d = DateTime(today.year, today.month, today.day - offset);
      return d;
    });

    final completedCount = summary.completedCount;
    final totalCount = summary.totalCount;
    final progress = summary.progress;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBody: true, // Floating nav bar'ın arkasında içerik zarifçe aksın
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 1. Üst Marka & Profil Barı
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.3 : 0.04,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: NodosLogo(
                        size: 26,
                        color: isDark ? Colors.white : AppColors.nodosDark,
                        chainColor: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'NODOS',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.2,
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'ZİNCİR',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.accent,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Zinciri Kırma, Alışkanlığını Kazan',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Seri rozeti (Streak Flame)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceSecondary
                            : AppColors.lightNavPill,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            size: 17,
                            color: Color(0xFFFF6B4A),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${summary.bestCurrentStreak} Gün',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Haftalık İnteraktif Zincir Takvimi Şeridi
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.25 : 0.03,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: weekDays.map((dayDate) {
                      final dayKey = HabitCompletion.formatDateKey(dayDate);
                      final isSelected = dayKey == selectedKey;
                      final grouped = ref.watch(completionsByHabitProvider);
                      final hasCompletion = summary.activeHabits.any(
                        (h) =>
                            h.id != null &&
                            (grouped[h.id!]?.contains(dayKey) ?? false),
                      );

                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            ref
                                .read(selectedDateProvider.notifier)
                                .selectDate(dayDate);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.nodosDark
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  HabitChainCalculator.weekdayShortTr[dayDate
                                          .weekday] ??
                                      '',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.8)
                                        : (isDark
                                              ? AppColors.darkTextMuted
                                              : AppColors.lightTextMuted),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  dayDate.day.toString(),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark
                                              ? AppColors.darkTextPrimary
                                              : AppColors.lightTextPrimary),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                // Zincir halkası noktası
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasCompletion
                                        ? AppColors.accent
                                        : (isSelected
                                              ? Colors.white.withValues(
                                                  alpha: 0.35,
                                                )
                                              : (isDark
                                                    ? AppColors.darkBorder
                                                    : AppColors.lightBorder)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            // 3. Günlük İlerleme Hero Kartı (Bugünkü Zincir Durumu)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF1E2430), const Color(0xFF161A22)]
                          : [const Color(0xFF222834), const Color(0xFF181B23)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.link_rounded,
                            color: AppColors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              selectedKey == todayKey
                                  ? 'Bugünkü Zincir Durumu'
                                  : '${selectedDate.day}.${selectedDate.month} Zincir Durumu',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$completedCount / $totalCount Tamamlandı',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // İlerleme Çubuğu
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              totalCount == 0
                                  ? 'İlk alışkanlığını ekleyerek zinciri başlat!'
                                  : progress >= 1.0
                                  ? '🎉 Harika! Seçili gündeki tüm zincirler korundu!'
                                  : summary.hasBrokenChain
                                  ? '${summary.brokenCount} zincir kırıldı — bugün tamamlayıp yeniden başla!'
                                  : 'Bugün ${totalCount - completedCount} halka daha ekle, zinciri kırma!',
                              style: TextStyle(
                                color:
                                    summary.hasBrokenChain && progress < 1.0
                                    ? const Color(0xFFFFB4AB)
                                    : Colors.white.withValues(alpha: 0.8),
                                fontSize: 11.5,
                                fontWeight:
                                    summary.hasBrokenChain && progress < 1.0
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '%${(progress * 100).toInt()}',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4. Bölüm Başlığı
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Alışkanlıklarım',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/habits'),
                      child: const Text(
                        'Tümünü Gör',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 5. İnteraktif Alışkanlık Kartları (Veritabanından gelen veriler)
            habitsState.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (error, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Veriler yüklenemedi: $error',
                      style: const TextStyle(color: AppColors.chainAlert),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              data: (habits) {
                final activeHabits = habits.where((h) => h.isActive).toList();
                if (activeHabits.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _emptyStateCard(context, isDark),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: activeHabits.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final habit = activeHabits[index];
                      return _chainHabitCard(
                        ref: ref,
                        habit: habit,
                        selectedDate: selectedDate,
                        isDark: isDark,
                      );
                    },
                  ),
                );
              },
            ),

            // Alt boşluk (Floating bar için bol alan)
            const SliverToBoxAdapter(child: SizedBox(height: 130)),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(),
    );
  }

  Widget _emptyStateCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.link_rounded,
              color: AppColors.accent,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Henüz bir zincirin yok',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'İlk alışkanlığını ekleyerek günlük takibine ve zincir serilerine hemen başla.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.go('/add-habit'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Yeni Alışkanlık Ekle'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.nodosDark,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Modern Zincir Görselleştirmeli Alışkanlık Kartı (veritabanı tabanlı).
  Widget _chainHabitCard({
    required WidgetRef ref,
    required Habit habit,
    required DateTime selectedDate,
    required bool isDark,
  }) {
    final habitId = habit.id;
    final stats = habitId != null
        ? ref.watch(habitProgressStatsProvider(habitId))
        : null;
    final isDone = stats?.isCompletedOn(selectedDate) ?? false;
    final isBroken = stats?.isBroken ?? false;
    final streak = stats?.currentStreak ?? 0;
    final recentDates =
        stats?.recentDates(selectedDate, days: 5) ??
        List.generate(5, (_) => selectedDate);
    final habitColor = Color(habit.color);

    return GestureDetector(
      onTap: () async {
        if (habitId == null) return;
        await ref
            .read(habitRepositoryProvider)
            .toggleCompletion(habitId, selectedDate);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDone
                ? AppColors.accent.withValues(alpha: 0.55)
                : isBroken
                ? AppColors.chainAlert.withValues(alpha: 0.45)
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isDone || isBroken ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isDone
                  ? AppColors.accent.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                // İkon Kutusu
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isDone
                        ? AppColors.accent.withValues(alpha: 0.15)
                        : habitColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    habit.iconData,
                    color: isDone ? AppColors.accent : habitColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: isDone
                              ? (isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary)
                              : (isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text(
                            habit.category,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.lightTextMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.lightTextMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Hedef: ${habit.targetDays} gün',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Tamamlama onay butonu
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: isDone ? AppColors.accent : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDone
                          ? AppColors.accent
                          : (isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder),
                      width: 1.8,
                    ),
                  ),
                  child: isDone
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 22,
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Alt Zincir Görselleştiricisi (Son 5 Günün Zincir Halkaları)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isBroken
                    ? AppColors.chainAlert.withValues(
                        alpha: isDark ? 0.16 : 0.08,
                      )
                    : (isDark
                          ? AppColors.darkSurfaceSecondary.withValues(
                              alpha: 0.6,
                            )
                          : AppColors.lightSurfaceSecondary.withValues(
                              alpha: 0.8,
                            )),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    isBroken ? Icons.link_off_rounded : Icons.link_rounded,
                    size: 15,
                    color: isBroken ? AppColors.chainAlert : AppColors.accent,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      isBroken
                          ? 'Zincir Kırıldı • Yeniden Başla'
                          : '$streak Günlük Zincir',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isBroken
                            ? AppColors.chainAlert
                            : AppColors.accent,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Zincir Halkaları (5 node)
                  Row(
                    children: List.generate(recentDates.length, (nodeIndex) {
                      final isLast = nodeIndex == recentDates.length - 1;
                      final nodeDate = recentDates[nodeIndex];
                      final nodeFilled = stats?.isCompletedOn(nodeDate) ?? false;
                      final nodeMissed =
                          !nodeFilled && (stats?.isMissedOn(nodeDate) ?? false);
                      final nextFilled =
                          !isLast &&
                          (stats?.isCompletedOn(recentDates[nodeIndex + 1]) ??
                              false);

                      return Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: nodeFilled
                                  ? AppColors.accent
                                  : nodeMissed
                                  ? AppColors.chainAlert.withValues(alpha: 0.25)
                                  : Colors.transparent,
                              border: Border.all(
                                color: nodeFilled
                                    ? AppColors.accent
                                    : nodeMissed
                                    ? AppColors.chainAlert
                                    : (isDark
                                          ? AppColors.darkBorder
                                          : AppColors.lightBorder),
                                width: 1.5,
                              ),
                            ),
                          ),
                          if (!isLast)
                            Container(
                              width: 8,
                              height: 1.5,
                              color: (nodeFilled && nextFilled)
                                  ? AppColors.accent
                                  : nodeMissed
                                  ? AppColors.chainAlert.withValues(alpha: 0.5)
                                  : (isDark
                                        ? AppColors.darkBorder
                                        : AppColors.lightBorder),
                            ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
