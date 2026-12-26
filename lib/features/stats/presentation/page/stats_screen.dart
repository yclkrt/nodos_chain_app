import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nodos_chain_app/core/theme/app_colors.dart';
import 'package:nodos_chain_app/features/habits/data/providers/habit_providers.dart';
import 'package:nodos_chain_app/widgets/common/custom_bottom_nav_bar.dart';

/// İstatistikler, haftalık zincir aktivite grafiği ve başarı rozetleri ekranı.
/// Veriler SQLite üzerinden Riverpod ile yönetilir.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final habitsAsync = ref.watch(habitsProvider);
    final stats = ref.watch(overallStatsProvider);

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
                'Rapor verileri yüklenemedi: $error',
                style: const TextStyle(color: AppColors.chainAlert),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (_) {
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Üst Başlık
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Raporlar & Analizler',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Zincir sürekliliğin ve genel başarı istatistiklerin.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 1. Özet Metrik Kartları (2x2 Grid)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: _metricCard(
                            title: 'Aktif Zincir',
                            value: '${stats.activeHabitCount}',
                            subtitle: stats.brokenHabitCount > 0
                                ? '${stats.brokenHabitCount} kırıldı'
                                : 'Tümü korunuyor',
                            icon: stats.brokenHabitCount > 0
                                ? Icons.link_off_rounded
                                : Icons.link_rounded,
                            color: stats.brokenHabitCount > 0
                                ? AppColors.chainAlert
                                : AppColors.accent,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricCard(
                            title: 'En Uzun Zincir',
                            value: '${stats.longestStreak} Gün',
                            subtitle: stats.longestStreakHabitName,
                            icon: Icons.local_fire_department_rounded,
                            color: const Color(0xFFFF6B4A),
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: _metricCard(
                            title: 'Genel Başarı',
                            value: '%${(stats.completionRate30Days * 100).toInt()}',
                            subtitle: 'Son 30 gün',
                            icon: Icons.insights_rounded,
                            color: const Color(0xFF3498DB),
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricCard(
                            title: 'Toplam Halka',
                            value: '${stats.totalCompletedRings}',
                            subtitle: 'Tamamlanan',
                            icon: Icons.verified_rounded,
                            color: const Color(0xFF9B59B6),
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Haftalık Zincir Aktivite Grafiği
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(24),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.bar_chart_rounded,
                                size: 20,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Haftalık Zincir Grafiği',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Ortalama: %${(stats.weeklyAverageRate * 100).toInt()}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Bar Grafiği
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: stats.weeklyActivity.map((item) {
                              final barHeight = item.ratio > 0
                                  ? (110.0 * item.ratio).clamp(8.0, 110.0)
                                  : 6.0;

                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${(item.ratio * 100).toInt()}%',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: item.isToday
                                          ? AppColors.accent
                                          : (isDark
                                                ? AppColors.darkTextMuted
                                                : AppColors.lightTextMuted),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: 28,
                                    height: barHeight,
                                    decoration: BoxDecoration(
                                      color: item.isToday
                                          ? AppColors.accent
                                          : (item.ratio > 0
                                                ? AppColors.accent.withValues(
                                                    alpha: 0.45,
                                                  )
                                                : (isDark
                                                      ? AppColors
                                                            .darkSurfaceSecondary
                                                      : AppColors
                                                            .lightNavPill)),
                                      borderRadius: BorderRadius.circular(8),
                                      gradient: item.isToday && item.ratio > 0
                                          ? const LinearGradient(
                                              colors: [
                                                AppColors.accent,
                                                Color(0xFF16A085),
                                              ],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: item.isToday
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: item.isToday
                                          ? (isDark
                                                ? AppColors.darkTextPrimary
                                                : AppColors.lightTextPrimary)
                                          : (isDark
                                                ? AppColors.darkTextMuted
                                                : AppColors.lightTextMuted),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Başarı Rozetleri (Badges)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
                    child: Text(
                      'Zincir Rozetleri',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: stats.badges.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final badge = stats.badges[index];
                      return _badgeTile(
                        title: badge.title,
                        description: badge.description,
                        icon: badge.icon,
                        isEarned: badge.isEarned,
                        progressText: badge.progressText,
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

  Widget _metricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? AppColors.darkTextMuted
                  : AppColors.lightTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeTile({
    required String title,
    required String description,
    required String icon,
    required bool isEarned,
    String? progressText,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEarned
              ? AppColors.accent.withValues(alpha: 0.4)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isEarned
                  ? AppColors.accent.withValues(alpha: 0.15)
                  : (isDark
                        ? AppColors.darkSurfaceSecondary
                        : AppColors.lightNavPill),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(icon, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                    if (isEarned) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: AppColors.accent,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                  ),
                ),
                if (progressText != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    progressText,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
