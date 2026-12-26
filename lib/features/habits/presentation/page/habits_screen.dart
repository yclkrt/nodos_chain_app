import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nodos_chain_app/core/theme/app_colors.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';
import 'package:nodos_chain_app/features/habits/data/providers/habit_providers.dart';
import 'package:nodos_chain_app/widgets/common/custom_bottom_nav_bar.dart';

/// Alışkanlıklar ve tüm zincirlerin yönetildiği modern liste ekranı.
/// Veriler SQLite üzerinden Riverpod ile yönetilir.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  int _selectedFilter = 0;

  Future<void> _confirmDelete(Habit habit) async {
    final habitId = habit.id;
    if (habitId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alışkanlığı Sil'),
        content: Text(
          '"${habit.name}" ve tüm zincir geçmişi silinecek. Devam etmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.chainAlert),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(habitRepositoryProvider).deleteHabit(habitId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final habitsAsync = ref.watch(habitsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: habitsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Veri yüklenemedi: $error',
                style: const TextStyle(color: AppColors.chainAlert),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (habits) {
            final activeHabits = habits.where((h) => h.isActive).toList();
            final completedGoalHabits = activeHabits.where((h) {
              if (h.id == null) return false;
              final stats = ref.watch(habitProgressStatsProvider(h.id!));
              return stats.status == ChainStatus.completedGoal;
            }).toList();
            final brokenHabits = activeHabits.where((h) {
              if (h.id == null) return false;
              final stats = ref.watch(habitProgressStatsProvider(h.id!));
              return stats.isBroken;
            }).toList();
            final ongoingHabits = activeHabits.where((h) {
              if (h.id == null) return true;
              final stats = ref.watch(habitProgressStatsProvider(h.id!));
              return !stats.isBroken &&
                  stats.status != ChainStatus.completedGoal;
            }).toList();

            final filteredHabits = switch (_selectedFilter) {
              1 => ongoingHabits,
              2 => brokenHabits,
              3 => completedGoalHabits,
              _ => activeHabits,
            };

            final filters = [
              'Tümü (${activeHabits.length})',
              'Devam Eden (${ongoingHabits.length})',
              'Kırılan (${brokenHabits.length})',
              'Tamamlanan (${completedGoalHabits.length})',
            ];

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Üst Başlık & Filtreler
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Zincirlerim',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.lightTextPrimary,
                                  ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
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
                                    Icons.link_rounded,
                                    size: 16,
                                    color: AppColors.accent,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${activeHabits.length} Aktif',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Devam eden zincirlerini incele ve ilerlemeni takip et.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                        ),
                        const SizedBox(height: 18),
                        // Filtreleme Sekmeleri
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: List.generate(filters.length, (index) {
                              final isSelected = _selectedFilter == index;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedFilter = index;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(right: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.nodosDark
                                        : (isDark
                                              ? AppColors.darkSurface
                                              : Colors.white),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.nodosDark
                                          : (isDark
                                                ? AppColors.darkBorder
                                                : AppColors.lightBorder),
                                    ),
                                  ),
                                  child: Text(
                                    filters[index],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : (isDark
                                                ? AppColors.darkTextSecondary
                                                : AppColors.lightTextSecondary),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Alışkanlık İlerleme Kartları (Veritabanından gelen veriler)
                if (filteredHabits.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.link_off_rounded,
                              size: 32,
                              color: AppColors.accent,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Bu filtrede alışkanlık bulunmuyor',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: () => context.go('/add-habit'),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Yeni Zincir Başlat'),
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
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: filteredHabits.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        return _habitProgressCard(
                          habit: filteredHabits[index],
                          isDark: isDark,
                        );
                      },
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 130)),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(),
    );
  }

  Widget _habitProgressCard({required Habit habit, required bool isDark}) {
    final color = Color(habit.color);
    final stats = habit.id != null
        ? ref.watch(habitProgressStatsProvider(habit.id!))
        : null;
    final streak = stats?.currentStreak ?? 0;
    final isBroken = stats?.isBroken ?? false;
    final progress = habit.targetDays > 0
        ? (streak / habit.targetDays).clamp(0.0, 1.0)
        : 0.0;
    final isGoalReached = streak >= habit.targetDays;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isGoalReached
              ? AppColors.accent.withValues(alpha: 0.5)
              : isBroken
              ? AppColors.chainAlert.withValues(alpha: 0.45)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: isGoalReached || isBroken ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(habit.iconData, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${habit.category} • ${habit.shortCreatedDate}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isGoalReached
                      ? AppColors.accent.withValues(alpha: 0.15)
                      : isBroken
                      ? AppColors.chainAlert.withValues(alpha: 0.14)
                      : (isDark
                            ? AppColors.darkSurfaceSecondary
                            : AppColors.lightNavPill),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isGoalReached
                          ? Icons.emoji_events_rounded
                          : isBroken
                          ? Icons.link_off_rounded
                          : Icons.local_fire_department_rounded,
                      size: 15,
                      color: isGoalReached
                          ? AppColors.accent
                          : isBroken
                          ? AppColors.chainAlert
                          : const Color(0xFFFF6B4A),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isBroken ? 'Kırıldı' : '$streak gün',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isGoalReached
                            ? AppColors.accent
                            : isBroken
                            ? AppColors.chainAlert
                            : (isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _confirmDelete(habit),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: isDark
                      ? AppColors.darkTextMuted
                      : AppColors.lightTextMuted,
                ),
                tooltip: 'Sil',
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Hedef İlerleme Çubuğu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isBroken
                      ? 'Zincir kırıldı • Bugün tamamla ve yeniden başla'
                      : 'Hedef: ${habit.targetDays} Günlük Zincir',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isBroken
                        ? AppColors.chainAlert
                        : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '%${(progress * 100).toInt()}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: isBroken ? AppColors.chainAlert : color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6.5,
              backgroundColor: isBroken
                  ? AppColors.chainAlert.withValues(alpha: 0.14)
                  : (isDark
                        ? AppColors.darkSurfaceSecondary
                        : AppColors.lightNavPill),
              valueColor: AlwaysStoppedAnimation<Color>(
                isBroken ? AppColors.chainAlert : color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
