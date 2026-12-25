import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/jlpt_levels.dart';
import '../../core/gamification/gamification_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/jlpt_level_picker.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/local/app_database.dart';
import '../grammar/conjugation_trainer_screen.dart';
import '../grammar/dialogue_screen.dart';
import '../grammar/jlpt_mini_test_screen.dart';
import '../grammar/sentence_builder_screen.dart';
import '../grammar/vocab_quiz_screen.dart';
import '../providers/app_providers.dart';
import '../study/flashcard_session_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.onSwitchTab});

  final void Function(int tabIndex) onSwitchTab;

  Future<void> _startDailyReview(
    BuildContext context,
    WidgetRef ref,
    String itemType, {
    String? topic,
    int? lessonNumber,
    String? title,
  }) async {
    final db = ref.read(appDatabaseProvider);
    final level = ref.read(appSettingsProvider).preferredLevel;
    final queue = await db.getStudyQueue(
      itemType: itemType,
      newLimit: 12,
      lessonNumber: lessonNumber,
      topic: topic,
      jlptLevel: level,
    );
    if (!context.mounted) return;
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Chưa có dữ liệu $level sẵn sàng để ôn tập.'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashcardSessionScreen(
          title:
              title ??
              (itemType == 'vocab' ? 'Ôn tập Từ vựng' : 'Ôn tập Kanji'),
          queue: queue,
        ),
      ),
    );
  }

  Future<void> _startWeakReview(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final level = ref.read(appSettingsProvider).preferredLevel;
    final queue = await db.getWeakStudyQueue(limit: 15, jlptLevel: level);
    if (!context.mounted) return;
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Chưa có thẻ hay quên ở cấp độ $level.'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashcardSessionScreen(
          title: 'Ôn cấp tốc thẻ hay quên',
          queue: queue,
        ),
      ),
    );
  }

  Future<void> _launchQuickMode(
    BuildContext context,
    WidgetRef ref,
    String modeId,
  ) async {
    final db = ref.read(appDatabaseProvider);
    final level = ref.read(appSettingsProvider).preferredLevel;
    switch (modeId) {
      case 'mode:kaiwa':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const DialogueScreen()),
        );
        return;
      case 'mode:builder':
        final grammars = await db.getGrammars(jlptLevel: level);
        if (!context.mounted) return;
        if (grammars.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Chưa có dữ liệu ghép câu cho JLPT $level.')),
          );
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SentenceBuilderScreen(
              grammars: grammars,
              topicLabel: 'Tất cả ngữ pháp $level',
              jlptLevel: level,
            ),
          ),
        );
        return;
      case 'mode:listening':
        final vocabs = await db.getVocabularies(jlptLevel: level);
        if (!context.mounted) return;
        if (vocabs.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Chưa có từ vựng $level cho bài nghe.')),
          );
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => VocabQuizScreen(items: vocabs, listeningOnly: true),
          ),
        );
        return;
      case 'mode:jlpt':
        final vocabs = await db.getVocabularies(jlptLevel: level);
        final kanjis = await db.getKanjis(jlptLevel: level);
        final grammars = await db.getGrammars(jlptLevel: level);
        if (!context.mounted) return;
        if (vocabs.isEmpty || kanjis.isEmpty || grammars.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Chưa đủ dữ liệu thi thử JLPT $level.')),
          );
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => JlptMiniTestScreen(
              vocabularies: vocabs,
              kanjis: kanjis,
              grammars: grammars,
              jlptLevel: level,
            ),
          ),
        );
        return;
      case 'mode:kana':
        onSwitchTab(1);
        return;
      case 'mode:grammar':
        onSwitchTab(3);
        return;
      case 'mode:conjugation':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ConjugationTrainerScreen(),
          ),
        );
        return;
    }
  }

  void _showPinManagerSheet(
    BuildContext context,
    WidgetRef ref,
    List<TopicProgressSummary> vocabTopics,
    List<TopicProgressSummary> kanjiTopics,
    String level,
  ) {
    final modes = [
      (id: 'mode:kaiwa', title: 'Hội thoại Kaiwa'),
      (id: 'mode:builder', title: 'Ghép câu Ngữ pháp'),
      (id: 'mode:listening', title: 'Nghe & Chọn'),
      (id: 'mode:jlpt', title: 'Thi thử JLPT $level'),
      (id: 'mode:kana', title: 'Kana Studio'),
      (id: 'mode:grammar', title: 'Tra cứu Ngữ pháp'),
      (id: 'mode:conjugation', title: 'Chia thể Động từ'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final pinned = sheetRef.watch(
              appSettingsProvider.select((s) => s.pinnedItems),
            );
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              maxChildSize: 0.9,
              minChildSize: 0.45,
              builder: (_, scrollCtrl) {
                return ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                  children: [
                    const Text(
                      'Ghim mục lên Trang chính',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Chọn các chủ đề và bài luyện bạn muốn kiểm soát hằng ngày.',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'CHẾ ĐỘ LUYỆN TẬP NHANH',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.mutedTextLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: modes.map((m) {
                        final active = pinned.contains(m.id);
                        return FilterChip(
                          selected: active,
                          label: Text(
                            m.title,
                            style: TextStyle(
                              color: active ? Colors.white : null,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          avatar: Icon(
                            active
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            size: 16,
                            color: active ? Colors.white : AppTheme.primaryIndigo,
                          ),
                          onSelected: (_) => sheetRef
                              .read(appSettingsProvider.notifier)
                              .togglePin(m.id),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'CHỦ ĐỀ TỪ VỰNG $level',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.mutedTextLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...vocabTopics.map((t) {
                      final pinId = 'topic:vocab:${t.topic}';
                      final active = pinned.contains(pinId);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: active,
                        title: Text(
                          t.topic,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('${t.startedCount}/${t.totalCount} từ'),
                        onChanged: (_) => sheetRef
                            .read(appSettingsProvider.notifier)
                            .togglePin(pinId),
                      );
                    }),
                    const SizedBox(height: 12),
                    Text(
                      'CHỦ ĐỀ KANJI $level',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.mutedTextLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...kanjiTopics.map((t) {
                      final pinId = 'topic:kanji:${t.topic}';
                      final active = pinned.contains(pinId);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: active,
                        title: Text(
                          t.topic,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('${t.startedCount}/${t.totalCount} chữ'),
                        onChanged: (_) => sheetRef
                            .read(appSettingsProvider.notifier)
                            .togglePin(pinId),
                      );
                    }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _showRankAndStreakSheet(
    BuildContext context,
    GamificationSnapshot gamification,
    Map<String, int> recentDailyReviews,
    int todayReviews,
  ) {
    final unlockedCount = gamification.badges.where((b) => b.unlocked).length;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryIndigo,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        gamification.rank.kanjiTitle,
                        style: const TextStyle(
                          color: Color(0xFFFFCA62),
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cấp ${gamification.rank.level}: ${gamification.rank.title} • ${gamification.totalXp} XP',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            gamification.rank.nextXp != null
                                ? 'Cần thêm ${gamification.xpToNext} XP để thăng cấp'
                                : 'Đã đạt cảnh giới cao nhất Nihongo Flow!',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '7 ngày gần nhất',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    SoftBadge(
                      label: '$todayReviews lượt hôm nay',
                      color: AppTheme.sakuraAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                WeeklyStreakStrip(countsByDate: recentDailyReviews),
                const SizedBox(height: 16),
                Text(
                  'Con dấu Hanko ($unlockedCount/${gamification.badges.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: gamification.badges.length,
                  itemBuilder: (_, index) {
                    final badge = gamification.badges[index];
                    return Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: badge.unlocked
                            ? AppTheme.sakuraAccent.withValues(alpha: 0.08)
                            : AppTheme.primaryIndigo.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Opacity(
                            opacity: badge.unlocked ? 1.0 : 0.35,
                            child: HankoStamp(
                              text: badge.stampChar,
                              size: 30,
                              color: badge.unlocked
                                  ? const Color(0xFFC83E31)
                                  : Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            badge.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            badge.unlocked ? 'Đã mở' : badge.progressText,
                            style: TextStyle(
                              fontSize: 9.5,
                              color: badge.unlocked
                                  ? AppTheme.matchaGreen
                                  : AppTheme.mutedTextLight,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final gamificationAsync = ref.watch(gamificationProvider);
    final settings = ref.watch(appSettingsProvider);
    final level = settings.preferredLevel;
    final levelMeta = kJlptLevels.firstWhere(
      (item) => item.code == level,
      orElse: () => kJlptLevels.first,
    );
    final db = ref.watch(appDatabaseProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) =>
              Center(child: Text('Lỗi khởi tạo dữ liệu: $err')),
          data: (summary) {
            final goalProgress =
                (summary.todayReviews / settings.dailyGoal).clamp(0.0, 1.0);
            final isLevelEmpty =
                summary.totalVocab == 0 &&
                summary.totalKanji == 0 &&
                summary.totalGrammar == 0;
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
                              color: AppTheme.primaryIndigo
                                  .withValues(alpha: 0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 44,
                              height: 44,
                              color: AppTheme.primaryIndigo,
                              alignment: Alignment.center,
                              child: const Text(
                                'あ',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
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
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                            ),
                            Text(
                              settings.isLoggedIn
                                  ? 'Xin chào, ${settings.user!.name}'
                                  : 'Sẵn sàng chinh phục JLPT $level',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: isDark
                                        ? Colors.white60
                                        : AppTheme.mutedTextLight,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      PressableScale(
                        onTap: () => onSwitchTab(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.darkSurface : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.darkBorder
                                  : AppTheme.cardBorderLight,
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
                                      ? (summary.unsyncedChanges == 0
                                            ? AppTheme.matchaGreen
                                            : AppTheme.warmAmber)
                                      : Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                settings.isLoggedIn ? 'Cloud' : 'Offline',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Hero Study Control Card
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF121E38), Color(0xFF1F3864)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryIndigo.withValues(alpha: 0.28),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: SeigaihaPainter(opacity: 0.055),
                            ),
                          ),
                          Positioned.fill(
                            child: CustomPaint(painter: FujiHorizonPainter()),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.local_fire_department_rounded,
                                            color: Color(0xFFFFCA62),
                                            size: 16,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${summary.streakDays} ngày',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    gamificationAsync.maybeWhen(
                                      data: (g) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE09F3E)
                                              .withValues(alpha: 0.25),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '${g.totalXp} XP • ${g.rank.title}',
                                          style: const TextStyle(
                                            color: Color(0xFFFFE2A8),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      orElse: () => const SizedBox.shrink(),
                                    ),
                                    const Spacer(),
                                    const JlptLevelPill(
                                      onDarkBackground: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            summary.totalDueCount > 0
                                                ? '${summary.totalDueCount} thẻ đang chờ ôn'
                                                : 'Bắt đầu phiên học hôm nay',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              height: 1.18,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            isLevelEmpty
                                                ? 'Gói JLPT $level sắp mở • Chạm JLPT $level để đổi cấp độ'
                                                : '${summary.newVocabAvailable} từ mới $level sẵn sàng mở khóa',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.78),
                                              fontSize: 12.5,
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
                                      size: 78,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PressableScale(
                                        onTap: () => _startDailyReview(
                                          context,
                                          ref,
                                          'vocab',
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.sakuraAccent,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.play_arrow_rounded,
                                                color: Colors.white,
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'Học Từ vựng',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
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
                                        onTap: () => _startDailyReview(
                                          context,
                                          ref,
                                          'kanji',
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.22),
                                            ),
                                          ),
                                          child: const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.brush_rounded,
                                                color: Colors.white,
                                                size: 17,
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'Ôn Kanji',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (summary.weakCount > 0) ...[
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFFFFE6AE),
                                        side: BorderSide(
                                          color: const Color(0xFFFFCA62)
                                              .withValues(alpha: 0.55),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      onPressed: () =>
                                          _startWeakReview(context, ref),
                                      icon: const Icon(
                                        Icons.replay_circle_filled_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        'Ôn cấp tốc ${summary.weakCount} thẻ hay quên',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (isLevelEmpty) ...[
                    JlptEmptyLevelCard(
                      level: level,
                      sectionTitle: 'học tập',
                      compact: true,
                    ),
                    const SizedBox(height: 12),
                  ],

                  // 3-Column Study Control Row
                  Row(
                    children: [
                      _MetricPillCard(
                        icon: Icons.schedule_rounded,
                        label: 'Đến hạn',
                        value: '${summary.totalDueCount}',
                        color: AppTheme.sakuraAccent,
                        onTap: () =>
                            _startDailyReview(context, ref, 'vocab'),
                      ),
                      const SizedBox(width: 8),
                      _MetricPillCard(
                        icon: Icons.verified_rounded,
                        label: 'Đã thuộc',
                        value: '${summary.masteredCount}',
                        color: AppTheme.matchaGreen,
                        onTap: () => onSwitchTab(2),
                      ),
                      const SizedBox(width: 8),
                      _MetricPillCard(
                        icon: Icons.replay_rounded,
                        label: 'Hay quên',
                        value: '${summary.weakCount}',
                        color: AppTheme.warmAmber,
                        onTap: () => summary.weakCount > 0
                            ? _startWeakReview(context, ref)
                            : onSwitchTab(2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Pinned Study & Review Control Section
                  FutureBuilder<List<List<TopicProgressSummary>>>(
                    future: Future.wait([
                      db.getTopicSummaries('vocab', jlptLevel: level),
                      db.getTopicSummaries('kanji', jlptLevel: level),
                    ]),
                    builder: (context, topicSnap) {
                      final vocabTopics =
                          topicSnap.data?[0] ?? const <TopicProgressSummary>[];
                      final kanjiTopics =
                          topicSnap.data?[1] ?? const <TopicProgressSummary>[];
                      final pinnedIds = settings.pinnedItems;

                      final pinnedTopicCards =
                          <({
                            String pinId,
                            String type,
                            TopicProgressSummary summary,
                          })>[];
                      for (final id in pinnedIds) {
                        if (id.startsWith('topic:vocab:')) {
                          final topic = id.substring('topic:vocab:'.length);
                          final match = vocabTopics
                              .where((t) => t.topic == topic)
                              .firstOrNull;
                          if (match != null) {
                            pinnedTopicCards.add((
                              pinId: id,
                              type: 'vocab',
                              summary: match,
                            ));
                          }
                        } else if (id.startsWith('topic:kanji:')) {
                          final topic = id.substring('topic:kanji:'.length);
                          final match = kanjiTopics
                              .where((t) => t.topic == topic)
                              .firstOrNull;
                          if (match != null) {
                            pinnedTopicCards.add((
                              pinId: id,
                              type: 'kanji',
                              summary: match,
                            ));
                          }
                        }
                      }

                      final modeCatalog = [
                        (
                          id: 'mode:kaiwa',
                          title: 'Hội thoại Kaiwa',
                          icon: Icons.forum_rounded,
                          color: AppTheme.sakuraAccent,
                        ),
                        (
                          id: 'mode:builder',
                          title: 'Ghép câu $level',
                          icon: Icons.extension_rounded,
                          color: AppTheme.matchaGreen,
                        ),
                        (
                          id: 'mode:listening',
                          title: 'Nghe & Chọn',
                          icon: Icons.headphones_rounded,
                          color: AppTheme.primaryIndigo,
                        ),
                        (
                          id: 'mode:jlpt',
                          title: 'Thi thử $level',
                          icon: Icons.school_rounded,
                          color: AppTheme.warmAmber,
                        ),
                        (
                          id: 'mode:kana',
                          title: 'Kana Studio',
                          icon: Icons.translate_rounded,
                          color: AppTheme.primaryIndigo,
                        ),
                        (
                          id: 'mode:grammar',
                          title: 'Ngữ pháp $level',
                          icon: Icons.menu_book_rounded,
                          color: AppTheme.matchaGreen,
                        ),
                        (
                          id: 'mode:conjugation',
                          title: 'Chia thể Động từ',
                          icon: Icons.auto_awesome_rounded,
                          color: AppTheme.sakuraAccent,
                        ),
                      ];
                      final pinnedModes = modeCatalog
                          .where((m) => pinnedIds.contains(m.id))
                          .toList();
                      final nextTopic = vocabTopics
                          .where((t) => t.startedCount < t.totalCount)
                          .firstOrNull ??
                          vocabTopics.firstOrNull;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isLevelEmpty && nextTopic != null) ...[
                            PremiumSurfaceCard(
                              radius: 20,
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppTheme.matchaGreen.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      nextTopic.sampleChar,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                        color: AppTheme.matchaGreen,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'CHẶNG TIẾP THEO • $level',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.matchaGreen,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          nextTopic.topic,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${nextTopic.startedCount}/${nextTopic.totalCount} từ đã mở',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.matchaGreen,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                    ),
                                    onPressed: () => _startDailyReview(
                                      context,
                                      ref,
                                      'vocab',
                                      topic: nextTopic.topic,
                                      lessonNumber: nextTopic.lessonNumber,
                                      title: nextTopic.topic,
                                    ),
                                    child: const Text(
                                      'Học tiếp',
                                      style: TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.push_pin_rounded,
                                    size: 18,
                                    color: AppTheme.sakuraAccent,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Đang ghim để học & ôn',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () => _showPinManagerSheet(
                                  context,
                                  ref,
                                  vocabTopics,
                                  kanjiTopics,
                                  level,
                                ),
                                icon: const Icon(Icons.tune_rounded, size: 16),
                                label: const Text(
                                  'Ghim thêm',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (pinnedTopicCards.isEmpty && pinnedModes.isEmpty)
                            PremiumSurfaceCard(
                              onTap: () => _showPinManagerSheet(
                                context,
                                ref,
                                vocabTopics,
                                kanjiTopics,
                                level,
                              ),
                              radius: 18,
                              padding: const EdgeInsets.all(16),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.push_pin_outlined,
                                    color: AppTheme.sakuraAccent,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Chạm để ghim các chủ đề & chế độ ôn tập ưu tiên lên đây.',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (pinnedTopicCards.isNotEmpty) ...[
                            SizedBox(
                              height: 132,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: pinnedTopicCards.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final item = pinnedTopicCards[index];
                                  final t = item.summary;
                                  final pct = t.totalCount == 0
                                      ? 0.0
                                      : (t.startedCount / t.totalCount)
                                            .clamp(0.0, 1.0);
                                  return SizedBox(
                                    width: 220,
                                    child: PremiumSurfaceCard(
                                      radius: 20,
                                      padding: const EdgeInsets.all(13),
                                      onTap: () => _startDailyReview(
                                        context,
                                        ref,
                                        item.type,
                                        topic: t.topic,
                                        lessonNumber: t.lessonNumber,
                                        title: t.topic,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              SoftBadge(
                                                label: item.type == 'vocab'
                                                    ? 'Từ vựng'
                                                    : 'Kanji',
                                                color: AppTheme.primaryIndigo,
                                              ),
                                              const SizedBox(width: 6),
                                              if (t.dueCount > 0)
                                                SoftBadge(
                                                  label: '${t.dueCount} ôn',
                                                  color: AppTheme.sakuraAccent,
                                                ),
                                              const Spacer(),
                                              GestureDetector(
                                                onTap: () => ref
                                                    .read(appSettingsProvider
                                                        .notifier)
                                                    .togglePin(item.pinId),
                                                child: const Icon(
                                                  Icons.push_pin_rounded,
                                                  size: 16,
                                                  color: AppTheme.sakuraAccent,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            t.topic,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const Spacer(),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${t.startedCount}/${t.totalCount} đã mở',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                              const Text(
                                                'Học ngay →',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.sakuraAccent,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            child: LinearProgressIndicator(
                                              value: pct,
                                              minHeight: 5,
                                              backgroundColor: AppTheme
                                                  .primaryIndigo
                                                  .withValues(alpha: 0.08),
                                              valueColor:
                                                  const AlwaysStoppedAnimation<
                                                    Color
                                                  >(AppTheme.matchaGreen),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (pinnedModes.isNotEmpty)
                            GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 2.85,
                              children: pinnedModes.map((m) {
                                return PremiumSurfaceCard(
                                  onTap: () =>
                                      _launchQuickMode(context, ref, m.id),
                                  radius: 16,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(m.icon, size: 19, color: m.color),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          m.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Khu vực học tập',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      HankoStamp(
                        text: '${levelMeta.kanjiLabel}\n$level',
                        size: 32,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Compact 2x2 Bento Grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.24,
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
                        subtitle:
                            '${summary.totalVocab} từ • ${summary.totalKanji} Kanji',
                        color: AppTheme.sakuraAccent,
                        onTap: () => onSwitchTab(2),
                      ),
                      _BentoModuleCard(
                        kanjiBadge: '文',
                        title: 'Ngữ pháp & Kaiwa',
                        subtitle: '${summary.totalGrammar} mẫu câu chuẩn',
                        color: AppTheme.matchaGreen,
                        onTap: () => onSwitchTab(3),
                      ),
                      _BentoModuleCard(
                        kanjiBadge: '試',
                        title: 'Thi thử & Quiz',
                        subtitle: 'Kiểm tra phản xạ $level',
                        color: AppTheme.warmAmber,
                        onTap: () => _launchQuickMode(context, ref, 'mode:jlpt'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Compact Rank & Hanko Summary Pill (tap to open details)
                  gamificationAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (g) {
                      final unlocked =
                          g.badges.where((b) => b.unlocked).length;
                      return PremiumSurfaceCard(
                        radius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        onTap: () => _showRankAndStreakSheet(
                          context,
                          g,
                          summary.recentDailyReviews,
                          summary.todayReviews,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryIndigo,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                g.rank.kanjiTitle,
                                style: const TextStyle(
                                  color: Color(0xFFFFCA62),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cấp ${g.rank.level}: ${g.rank.title} (${g.totalXp} XP)',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Con dấu Hanko: $unlocked/${g.badges.length} • Nhấn xem chi tiết',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      );
                    },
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
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: PremiumSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        radius: 16,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700, fontSize: 11),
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
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.16),
                      color.withValues(alpha: 0.06),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  kanjiBadge,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_forward_rounded, size: 14, color: color),
              ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppTheme.mutedTextLight, fontSize: 11.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
