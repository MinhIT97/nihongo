import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_flow/core/srs/fsrs_scheduler.dart';
import 'package:nihongo_flow/data/local/app_database.dart';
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
            'pattern': 'N1 は N2 です',
            'title_vi': 'N1 là N2',
            'formation': 'N1 + は + N2 + です',
            'explanation_vi': 'Câu khẳng định lịch sự',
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
  });
}
