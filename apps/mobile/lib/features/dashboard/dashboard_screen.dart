import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../grammar/vocab_quiz_screen.dart';
import '../providers/app_providers.dart';
import '../study/flashcard_session_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.onSwitchTab});

  final void Function(int tabIndex) onSwitchTab;

  Future<void> _startDailyReview(BuildContext context, WidgetRef ref, String itemType) async {
    final db = ref.read(appDatabaseProvider);
    final queue = await db.getStudyQueue(itemType: itemType, newLimit: 10);
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashcardSessionScreen(
          title: itemType == 'vocab' ? 'Ôn tập Từ vựng' : 'Ôn tập Kanji',
          queue: queue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final settings = ref.watch(appSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Lỗi khởi tạo dữ liệu: $err')),
          data: (summary) {
            final goalProgress = (summary.todayReviews / settings.dailyGoal).clamp(0.0, 1.0);
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                children: [
                  // Branded Top Bar
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryIndigo.withValues(alpha: 0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 46,
                            height: 46,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 46,
                              height: 46,
                              color: AppTheme.primaryIndigo,
                              alignment: Alignment.center,
                              child: const Text(
                                'あ',
                                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nihongo Flow',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                            ),
                            Text(
                              settings.isLoggedIn ? 'Xin chào, ${settings.user!.name}' : 'Sẵn sàng chinh phục JLPT N5',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: isDark ? Colors.white60 : AppTheme.mutedTextLight,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      PressableScale(
                        onTap: () => onSwitchTab(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.darkSurface : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight,
                            ),
                            boxShadow: AppTheme.softShadow(context),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: settings.isLoggedIn
                                      ? (summary.unsyncedChanges == 0 ? AppTheme.matchaGreen : AppTheme.warmAmber)
                                      : Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                settings.isLoggedIn ? 'Cloud' : 'Offline',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Hero Japanese Bento Card with Seigaiha waves + Mount Fuji silhouette
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF121E38), Color(0xFF1F3864)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryIndigo.withValues(alpha: 0.30),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: SeigaihaPainter(opacity: 0.055)),
                          ),
                          Positioned.fill(
                            child: CustomPaint(painter: FujiHorizonPainter()),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.local_fire_department_rounded,
                                              color: Color(0xFFFFCA62), size: 17),
                                          const SizedBox(width: 5),
                                          Text(
                                            '${summary.streakDays} ngày streak',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppTheme.sakuraAccent,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'JLPT N5',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            summary.totalDueCount > 0
                                                ? '${summary.totalDueCount} thẻ đang chờ ôn'
                                                : 'Bắt đầu phiên học hôm nay',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              height: 1.18,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${summary.newVocabAvailable} từ mới N5 sẵn sàng mở khóa',
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.78),
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    DailyGoalRing(
                                      progress: goalProgress,
                                      centerText: '${summary.todayReviews}',
                                      subText: '/${settings.dailyGoal} thẻ',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PressableScale(
                                        onTap: () => _startDailyReview(context, ref, 'vocab'),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          decoration: BoxDecoration(
                                            color: AppTheme.sakuraAccent,
                                            borderRadius: BorderRadius.circular(16),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppTheme.sakuraAccent.withValues(alpha: 0.4),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.play_arrow_rounded, color: Colors.white),
                                              SizedBox(width: 6),
                                              Text(
                                                'Học Từ vựng',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: PressableScale(
                                        onTap: () => _startDailyReview(context, ref, 'kanji'),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                                          ),
                                          child: const Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.brush_rounded, color: Colors.white, size: 18),
                                              SizedBox(width: 6),
                                              Text(
                                                'Ôn Kanji',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 7-Day Activity Strip
                  PremiumSurfaceCard(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    radius: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Nhịp học 7 ngày qua',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            SoftBadge(
                              label: '${summary.todayReviews} lượt hôm nay',
                              color: AppTheme.sakuraAccent,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        WeeklyStreakStrip(countsByDate: summary.recentDailyReviews),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3-Column Metrics
                  Row(
                    children: [
                      _MetricPillCard(
                        icon: Icons.schedule_rounded,
                        label: 'Đến hạn',
                        value: '${summary.totalDueCount}',
                        color: AppTheme.sakuraAccent,
                      ),
                      const SizedBox(width: 10),
                      _MetricPillCard(
                        icon: Icons.verified_rounded,
                        label: 'Đã thuộc',
                        value: '${summary.masteredCount}',
                        color: AppTheme.matchaGreen,
                      ),
                      const SizedBox(width: 10),
                      _MetricPillCard(
                        icon: Icons.cloud_upload_rounded,
                        label: 'Chờ Sync',
                        value: '${summary.unsyncedChanges}',
                        color: AppTheme.warmAmber,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Khu vực học tập',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const HankoStamp(text: '初級\nN5', size: 34),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 2x2 Bento Grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.08,
                    children: [
                      _BentoModuleCard(
                        kanjiBadge: 'あ',
                        title: 'Kana Studio',
                        subtitle: '${summary.totalKana} chữ • Tập viết',
                        color: AppTheme.primaryIndigo,
                        onTap: () => onSwitchTab(1),
                      ),
                      _BentoModuleCard(
                        kanjiBadge: '漢',
                        title: 'Từ & Kanji',
                        subtitle: '${summary.totalVocab} từ • ${summary.totalKanji} Kanji',
                        color: AppTheme.sakuraAccent,
                        onTap: () => onSwitchTab(2),
                      ),
                      _BentoModuleCard(
                        kanjiBadge: '文',
                        title: 'Ngữ pháp N5',
                        subtitle: '${summary.totalGrammar} mẫu câu chuẩn',
                        color: AppTheme.matchaGreen,
                        onTap: () => onSwitchTab(3),
                      ),
                      _BentoModuleCard(
                        kanjiBadge: '試',
                        title: 'Quiz Nhanh',
                        subtitle: 'Kiểm tra phản xạ 10 câu',
                        color: AppTheme.warmAmber,
                        onTap: () async {
                          final vocabs = await ref.read(appDatabaseProvider).getVocabularies();
                          if (!context.mounted || vocabs.isEmpty) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => VocabQuizScreen(items: vocabs)),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MetricPillCard extends StatelessWidget {
  const _MetricPillCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: PremiumSurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        radius: 18,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoModuleCard extends StatelessWidget {
  const _BentoModuleCard({
    required this.kanjiBadge,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String kanjiBadge;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0.06)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  kanjiBadge,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_forward_rounded, size: 15, color: color),
              ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.mutedTextLight,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
