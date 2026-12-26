import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_flow/core/srs/fsrs_scheduler.dart';
import 'package:nihongo_flow/core/theme/app_theme.dart';
import 'package:nihongo_flow/core/utils/validators.dart';
import 'package:nihongo_flow/core/widgets/premium_widgets.dart';
import 'package:nihongo_flow/data/local/app_database.dart';
import 'package:nihongo_flow/data/models/dialogue_item.dart';
import 'package:nihongo_flow/data/models/grammar_item.dart';
import 'package:nihongo_flow/features/grammar/conjugation_trainer_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('FsrsScheduler', () {
    const scheduler = FsrsScheduler();

    test('schedules initial ratings with increasing intervals', () {
      final now = DateTime.utc(2026, 12, 13, 10, 0);
      final initial = SrsScheduleState.initial();

      final again = scheduler.schedule(initial, SrsRating.again, now: now);
      final hard = scheduler.schedule(initial, SrsRating.hard, now: now);
      final good = scheduler.schedule(initial, SrsRating.good, now: now);
      final easy = scheduler.schedule(initial, SrsRating.easy, now: now);

      expect(again.state, 'learning');
      expect(again.scheduledDays, 0);
      expect(again.lapses, 1);

      expect(hard.scheduledDays, 1);
      expect(good.state, 'review');
      expect(good.scheduledDays, greaterThanOrEqualTo(2));
      expect(easy.scheduledDays, greaterThan(good.scheduledDays));
    });

    test('grows stability across consecutive good reviews and handles lapse', () {
      final t1 = DateTime.utc(2026, 12, 13, 10, 0);
      final s1 = scheduler.schedule(SrsScheduleState.initial(), SrsRating.good, now: t1);

      final t2 = t1.add(Duration(days: s1.scheduledDays));
      final s2 = scheduler.schedule(s1, SrsRating.good, now: t2);

      expect(s2.scheduledDays, greaterThan(s1.scheduledDays));
      expect(s2.reps, 2);

      final t3 = t2.add(const Duration(days: 1));
      final lapsed = scheduler.schedule(s2, SrsRating.again, now: t3);
      expect(lapsed.state, 'relearning');
      expect(lapsed.lapses, 1);
    });
  });

  group('AppDatabase offline SRS + sync tracking', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      await db.seedFromLists(
        kanas: [
          {
            'id': 'h_a',
            'char': 'あ',
            'romaji': 'a',
            'type': 'hiragana',
            'category': 'seion',
            'row_group': 'a',
            'stroke_count': 3,
          },
        ],
        kanjis: [
          {
            'id': 'kanji_1',
            'character': '日',
            'han_viet': 'NHẬT',
            'meaning_vi': 'Ngày / Mặt trời',
            'on_yomi': ['ニチ'],
            'kun_yomi': ['ひ'],
            'stroke_count': 4,
            'jlpt_level': 'N5',
            'topic': 'Thời gian & Lịch',
            'examples': [],
          },
          {
            'id': 'kanji_2',
            'character': '一',
            'han_viet': 'NHẤT',
            'meaning_vi': 'Số một',
            'on_yomi': ['イチ'],
            'kun_yomi': ['ひと'],
            'stroke_count': 1,
            'jlpt_level': 'N5',
            'topic': 'Số đếm & Tiền tệ',
            'examples': [],
          },
        ],
        vocabularies: [
          {
            'id': 'voc_1',
            'lesson_number': 1,
            'topic': 'Chào hỏi',
            'word': 'こんにちは',
            'reading': 'こんにちは',
            'romaji': 'konnichiwa',
            'meaning_vi': 'Xin chào',
            'part_of_speech': 'Cụm từ',
            'jlpt_level': 'N5',
            'kanji_refs': [],
          },
        ],
        grammars: [
          {
            'id': 'gram_1',
            'lesson_number': 1,
            'topic': 'Giới thiệu & Khẳng định',
            'pattern': 'N1 は N2 です',
            'title_vi': 'N1 là N2',
            'formation': 'N1 + は + N2 + です',
            'explanation_vi': 'Câu khẳng định lịch sự',
            'jlpt_level': 'N5',
            'examples': [],
          },
          {
            'id': 'gram_2',
            'lesson_number': 2,
            'topic': 'Chỉ thị & Sở hữu',
            'pattern': 'これ / それ / あれ',
            'title_vi': 'Đại từ chỉ thị vật',
            'formation': 'これ + は + N + です',
            'explanation_vi': 'Chỉ vật gần người nói/nghe',
            'jlpt_level': 'N5',
            'examples': [],
          },
        ],
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('records review, updates dashboard summary, and clears dirty flags after sync', () async {
      final queue = await db.getStudyQueue(itemType: 'vocab');
      expect(queue.length, 1);

      await db.recordReview(
        itemType: queue.first.itemType,
        itemId: queue.first.itemId,
        currentState: queue.first.scheduleState,
        rating: SrsRating.good,
      );

      final summary = await db.getDashboardSummary();
      expect(summary.todayReviews, 1);
      expect(summary.streakDays, 1);
      expect(summary.unsyncedChanges, 3); // 1 card + 1 review log + 1 daily stat

      final payload = await db.buildPendingSyncPayload();
      expect((payload['cards'] as List).length, 1);
      expect((payload['review_logs'] as List).length, 1);
      expect((payload['daily_stats'] as List).length, 1);

      await db.applyServerSyncResponse(
        {'cards': [], 'daily_stats': []},
        submittedPayload: payload,
      );
      final afterSync = await db.getDashboardSummary();
      expect(afterSync.unsyncedChanges, 0);
    });

    test('filters kanjis, grammars, study queue, and computes topic summaries', () async {
      final filteredKanjis = await db.getKanjis(topic: 'Thời gian & Lịch');
      expect(filteredKanjis.map((k) => k.id), ['kanji_1']);

      final filteredGrammars = await db.getGrammars(topic: 'Chỉ thị & Sở hữu');
      expect(filteredGrammars.map((g) => g.id), ['gram_2']);

      final kanjiQueue = await db.getStudyQueue(
        itemType: 'kanji',
        topic: 'Số đếm & Tiền tệ',
      );
      expect(kanjiQueue.length, 1);
      expect(kanjiQueue.first.itemId, 'kanji_2');

      await db.recordReview(
        itemType: kanjiQueue.first.itemType,
        itemId: kanjiQueue.first.itemId,
        currentState: kanjiQueue.first.scheduleState,
        rating: SrsRating.good,
      );

      final summaries = await db.getTopicSummaries('kanji');
      expect(summaries.length, 2);
      final numSummary = summaries.firstWhere(
        (s) => s.topic == 'Số đếm & Tiền tệ',
      );
      expect(numSummary.totalCount, 1);
      expect(numSummary.startedCount, 1);
    });

    test('tracks weak cards and computes XP, rank, and unlocked Hanko badges', () async {
      final vocabQueue = await db.getStudyQueue(itemType: 'vocab');
      expect(vocabQueue.length, 1);

      await db.recordReview(
        itemType: vocabQueue.first.itemType,
        itemId: vocabQueue.first.itemId,
        currentState: vocabQueue.first.scheduleState,
        rating: SrsRating.again,
      );

      final summary = await db.getDashboardSummary();
      expect(summary.weakCount, 1);

      final weakQueue = await db.getWeakStudyQueue();
      expect(weakQueue.map((q) => q.itemId), ['voc_1']);

      final gamification = await db.getGamificationSnapshot(bonusXp: 210);
      expect(gamification.totalXp, 215); // 5 XP from lapsed review + 210 bonus XP
      expect(gamification.rank.title, 'Hạ nhẫn');
      final firstStep = gamification.badges.firstWhere((b) => b.id == 'first_step');
      final topicOne = gamification.badges.firstWhere((b) => b.id == 'topic_1');
      expect(firstStep.unlocked, isTrue);
      expect(topicOne.unlocked, isTrue);
    });

    test('filters content cleanly by JLPT level and reports level counts', () async {
      final n5Vocab = await db.getVocabularies(jlptLevel: 'N5');
      final n4Vocab = await db.getVocabularies(jlptLevel: 'N4');
      final n4Kanjis = await db.getKanjis(jlptLevel: 'N4');
      final n4Grammars = await db.getGrammars(jlptLevel: 'N4');
      final n4Summary = await db.getDashboardSummary(jlptLevel: 'N4');
      final counts = await db.getLevelContentCounts();

      expect(n5Vocab.length, 1);
      expect(n4Vocab, isEmpty);
      expect(n4Kanjis, isEmpty);
      expect(n4Grammars, isEmpty);
      expect(n4Summary.totalVocab, 0);
      expect(n4Summary.totalKanji, 0);
      expect(n4Summary.totalGrammar, 0);
      expect(counts['N5']?.vocab, 1);
      expect(counts['N5']?.kanji, 2);
      expect(counts['N5']?.grammar, 2);
      expect(counts['N4'], (vocab: 0, kanji: 0, grammar: 0));

      // A mastered N5 card must not leak into N4 masteredCount.
      final n5VocabCard = await db.getStudyQueue(itemType: 'vocab', jlptLevel: 'N5');
      await db.recordReview(
        itemType: 'vocab',
        itemId: n5VocabCard.first.itemId,
        currentState: const SrsScheduleState(
          state: 'review',
          stability: 14,
          difficulty: 4,
          elapsedDays: 5,
          scheduledDays: 10,
          reps: 4,
          lapses: 0,
          dueAt: null,
          lastReviewedAt: null,
        ),
        rating: SrsRating.good,
      );
      final n5After = await db.getDashboardSummary(jlptLevel: 'N5');
      final n4After = await db.getDashboardSummary(jlptLevel: 'N4');
      expect(n5After.masteredCount, 1);
      expect(n4After.masteredCount, 0);
    });

    test('validates auth forms with accurate Vietnamese messages', () {
      expect(AppValidators.normalizeEmail('  User@Example.COM '), 'user@example.com');
      final regErrors = AppValidators.validateAuthForm(
        isRegister: true,
        name: 'A',
        email: 'bad-email',
        password: '123',
      );
      expect(regErrors.name, 'Họ và tên cần tối thiểu 2 ký tự.');
      expect(regErrors.email, 'Địa chỉ email không đúng định dạng.');
      expect(regErrors.password, 'Mật khẩu cần tối thiểu 8 ký tự.');

      final loginErrors = AppValidators.validateAuthForm(
        isRegister: false,
        name: '',
        email: 'user@example.com',
        password: 'secret',
      );
      expect(loginErrors.hasErrors, isFalse);
    });

    testWidgets('HankoStamp scales multi-line text without overflow at large text scale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Center(
              child: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: HankoStamp(
                  text: '完了\nGOOD',
                  size: 68,
                  color: AppTheme.matchaGreen,
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('完了\nGOOD'), findsOneWidget);
    });

    test('loads all 28 Mini Kaiwa dialogues (N5-N1), conjugation entries, and splits grammar chunks', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final dialogues = await DialogueItem.loadFromAssets();
      expect(dialogues.length, 28);
      expect(dialogues.where((d) => d.jlptLevel == 'N5').length, 12);
      expect(dialogues.where((d) => d.jlptLevel == 'N4').length, 4);
      expect(dialogues.where((d) => d.jlptLevel == 'N3').length, 4);
      expect(dialogues.where((d) => d.jlptLevel == 'N2').length, 4);
      expect(dialogues.where((d) => d.jlptLevel == 'N1').length, 4);
      for (final d in dialogues) {
        expect(d.lines.length, greaterThanOrEqualTo(4));
      }

      expect(kConjugationEntries.length, greaterThanOrEqualTo(9));

      const example = GrammarExample(
        ja: '私はミンです。',
        furigana: 'わたしはミンです。',
        vi: 'Tôi là Minh.',
        chunks: ['私は', 'ミン', 'です。'],
      );
      expect(example.resolvedChunks(), ['私は', 'ミン', 'です。']);
    });

    test('seeds full bundled N5 to N1 assets into AppDatabase without errors', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final bundledDb = AppDatabase(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      await bundledDb.ensureSeededFromAssets();
      final counts = await bundledDb.getLevelContentCounts();
      final n1Dialogues = await bundledDb.getDialogues(jlptLevel: 'N1');
      final linkedVocab = await bundledDb.getVocabulariesForKanji('日');

      expect(counts['N5']?.vocab, 199);
      expect(counts['N5']?.kanji, 109);
      expect(counts['N5']?.grammar, 35);
      for (final lvl in ['N4', 'N3', 'N2', 'N1']) {
        expect(counts[lvl]?.vocab, 60);
        expect(counts[lvl]?.kanji, 30);
        expect(counts[lvl]?.grammar, 16);
      }
      expect(n1Dialogues.length, 4);
      expect(linkedVocab, isNotEmpty);

      await bundledDb.close();
    });

    testWidgets('ChoiceChip renders high-contrast text and fill in AppTheme.light', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Row(
              children: [
                ChoiceChip(
                  label: const Text('Unselected'),
                  selected: false,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Text('Selected'),
                  selected: true,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );

      final unselectedRichText = tester.widget<RichText>(
        find.descendant(of: find.text('Unselected'), matching: find.byType(RichText)),
      );
      final selectedRichText = tester.widget<RichText>(
        find.descendant(of: find.text('Selected'), matching: find.byType(RichText)),
      );

      expect(unselectedRichText.text.style?.color, AppTheme.primaryIndigo);
      expect(selectedRichText.text.style?.color, Colors.white);
    });
  });
}
