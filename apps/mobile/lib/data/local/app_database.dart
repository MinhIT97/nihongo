import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/srs/fsrs_scheduler.dart';
import '../models/grammar_item.dart';
import '../models/kana_item.dart';
import '../models/kanji_item.dart';
import '../models/srs_models.dart';
import '../models/vocab_item.dart';

class StudyQueueItem {
  const StudyQueueItem({
    required this.itemType,
    required this.itemId,
    required this.scheduleState,
    this.vocab,
    this.kanji,
  });

  final String itemType; // vocab | kanji
  final String itemId;
  final SrsScheduleState scheduleState;
  final VocabItem? vocab;
  final KanjiItem? kanji;
}

class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    String? customPath,
    FsrsScheduler? scheduler,
  }) : _factory = factory,
       _customPath = customPath,
       _scheduler = scheduler ?? const FsrsScheduler();

  final DatabaseFactory? _factory;
  final String? _customPath;
  final FsrsScheduler _scheduler;
  final Uuid _uuid = const Uuid();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath =
        _customPath ?? p.join(await getDatabasesPath(), 'nihongo_flow.db');
    final openFn = _factory != null ? _factory.openDatabase : openDatabase;
    _db = await openFn(
      dbPath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _db!;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE kanas (
        id TEXT PRIMARY KEY,
        char TEXT NOT NULL,
        romaji TEXT NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        row_group TEXT NOT NULL,
        stroke_count INTEGER NOT NULL,
        mnemonic TEXT,
        example_word TEXT,
        example_meaning TEXT,
        sort_order INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE kanjis (
        id TEXT PRIMARY KEY,
        character TEXT NOT NULL,
        han_viet TEXT NOT NULL,
        meaning_vi TEXT NOT NULL,
        on_yomi TEXT NOT NULL,
        kun_yomi TEXT NOT NULL,
        stroke_count INTEGER NOT NULL,
        radical TEXT,
        jlpt_level TEXT NOT NULL,
        mnemonic_vi TEXT,
        examples TEXT,
        sort_order INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE vocabularies (
        id TEXT PRIMARY KEY,
        lesson_number INTEGER NOT NULL,
        topic TEXT NOT NULL,
        word TEXT NOT NULL,
        reading TEXT NOT NULL,
        romaji TEXT NOT NULL,
        meaning_vi TEXT NOT NULL,
        part_of_speech TEXT NOT NULL,
        jlpt_level TEXT NOT NULL,
        kanji_refs TEXT,
        example_ja TEXT,
        example_furigana TEXT,
        example_vi TEXT,
        sort_order INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE grammars (
        id TEXT PRIMARY KEY,
        lesson_number INTEGER NOT NULL,
        pattern TEXT NOT NULL,
        title_vi TEXT NOT NULL,
        formation TEXT NOT NULL,
        explanation_vi TEXT NOT NULL,
        jlpt_level TEXT NOT NULL,
        examples TEXT NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE srs_cards (
        item_type TEXT NOT NULL,
        item_id TEXT NOT NULL,
        state TEXT NOT NULL,
        stability REAL NOT NULL,
        difficulty REAL NOT NULL,
        elapsed_days INTEGER NOT NULL,
        scheduled_days INTEGER NOT NULL,
        reps INTEGER NOT NULL,
        lapses INTEGER NOT NULL,
        due_at TEXT,
        last_reviewed_at TEXT,
        client_updated_at TEXT NOT NULL,
        is_dirty INTEGER NOT NULL DEFAULT 1,
        PRIMARY KEY (item_type, item_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE review_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_type TEXT NOT NULL,
        item_id TEXT NOT NULL,
        rating INTEGER NOT NULL,
        state_before TEXT NOT NULL,
        state_after TEXT NOT NULL,
        stability_after REAL NOT NULL,
        difficulty_after REAL NOT NULL,
        scheduled_days INTEGER NOT NULL,
        client_log_uuid TEXT NOT NULL UNIQUE,
        study_date TEXT NOT NULL,
        reviewed_at TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_stats (
        study_date TEXT PRIMARY KEY,
        reviews_count INTEGER NOT NULL DEFAULT 0,
        new_cards_count INTEGER NOT NULL DEFAULT 0,
        correct_count INTEGER NOT NULL DEFAULT 0,
        study_seconds INTEGER NOT NULL DEFAULT 0,
        client_updated_at TEXT NOT NULL,
        is_dirty INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE review_logs ADD COLUMN study_date TEXT');
      await db.execute(
        "UPDATE review_logs SET study_date = substr(reviewed_at, 1, 10) WHERE study_date IS NULL",
      );
      await db.execute(
        'CREATE INDEX review_logs_study_date_idx ON review_logs(study_date)',
      );
    }
  }

  Future<void> ensureSeededFromAssets([AssetBundle? bundle]) async {
    final db = await database;
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM vocabularies'),
        ) ??
        0;
    if (count > 0) return;

    final loader = bundle ?? rootBundle;
    final kanas = jsonDecode(
      await loader.loadString('assets/datasets/kana.json'),
    ) as List<dynamic>;
    final kanjis = jsonDecode(
      await loader.loadString('assets/datasets/kanji_n5.json'),
    ) as List<dynamic>;
    final vocabs = jsonDecode(
      await loader.loadString('assets/datasets/vocab_n5.json'),
    ) as List<dynamic>;
    final grammars = jsonDecode(
      await loader.loadString('assets/datasets/grammar_n5.json'),
    ) as List<dynamic>;

    await seedFromLists(
      kanas: kanas.cast<Map<String, dynamic>>(),
      kanjis: kanjis.cast<Map<String, dynamic>>(),
      vocabularies: vocabs.cast<Map<String, dynamic>>(),
      grammars: grammars.cast<Map<String, dynamic>>(),
    );
  }

  Future<void> seedFromLists({
    required List<Map<String, dynamic>> kanas,
    required List<Map<String, dynamic>> kanjis,
    required List<Map<String, dynamic>> vocabularies,
    required List<Map<String, dynamic>> grammars,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();

      for (var i = 0; i < kanas.length; i++) {
        final item = kanas[i];
        batch.insert('kanas', {
          'id': item['id'],
          'char': item['char'],
          'romaji': item['romaji'],
          'type': item['type'],
          'category': item['category'],
          'row_group': item['row_group'],
          'stroke_count': item['stroke_count'] ?? 1,
          'mnemonic': item['mnemonic'],
          'example_word': item['example_word'],
          'example_meaning': item['example_meaning'],
          'sort_order': item['sort_order'] ?? (i + 1),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      for (var i = 0; i < kanjis.length; i++) {
        final item = kanjis[i];
        batch.insert('kanjis', {
          'id': item['id'],
          'character': item['character'],
          'han_viet': item['han_viet'],
          'meaning_vi': item['meaning_vi'],
          'on_yomi': jsonEncode(item['on_yomi'] ?? const []),
          'kun_yomi': jsonEncode(item['kun_yomi'] ?? const []),
          'stroke_count': item['stroke_count'] ?? 1,
          'radical': item['radical'],
          'jlpt_level': item['jlpt_level'] ?? 'N5',
          'mnemonic_vi': item['mnemonic_vi'],
          'examples': jsonEncode(item['examples'] ?? const []),
          'sort_order': item['sort_order'] ?? (i + 1),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      for (var i = 0; i < vocabularies.length; i++) {
        final item = vocabularies[i];
        batch.insert('vocabularies', {
          'id': item['id'],
          'lesson_number': item['lesson_number'] ?? 1,
          'topic': item['topic'],
          'word': item['word'],
          'reading': item['reading'],
          'romaji': item['romaji'],
          'meaning_vi': item['meaning_vi'],
          'part_of_speech': item['part_of_speech'],
          'jlpt_level': item['jlpt_level'] ?? 'N5',
          'kanji_refs': jsonEncode(item['kanji_refs'] ?? const []),
          'example_ja': item['example_ja'],
          'example_furigana': item['example_furigana'],
          'example_vi': item['example_vi'],
          'sort_order': item['sort_order'] ?? (i + 1),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      for (var i = 0; i < grammars.length; i++) {
        final item = grammars[i];
        batch.insert('grammars', {
          'id': item['id'],
          'lesson_number': item['lesson_number'] ?? 1,
          'pattern': item['pattern'],
          'title_vi': item['title_vi'],
          'formation': item['formation'],
          'explanation_vi': item['explanation_vi'],
          'jlpt_level': item['jlpt_level'] ?? 'N5',
          'examples': jsonEncode(item['examples'] ?? const []),
          'sort_order': item['sort_order'] ?? (i + 1),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await batch.commit(noResult: true);
    });
  }

  Future<List<KanaItem>> getKanas({String? type, String? category}) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (type != null) {
      whereParts.add('type = ?');
      args.add(type);
    }
    if (category != null) {
      whereParts.add('category = ?');
      args.add(category);
    }

    final rows = await db.query(
      'kanas',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    return rows.map(KanaItem.fromMap).toList();
  }

  Future<List<KanjiItem>> getKanjis({String? search}) async {
    final db = await database;
    if (search == null || search.trim().isEmpty) {
      final rows = await db.query('kanjis', orderBy: 'sort_order ASC');
      return rows.map(KanjiItem.fromMap).toList();
    }
    final q = '%${search.trim()}%';
    final rows = await db.query(
      'kanjis',
      where: 'character LIKE ? OR han_viet LIKE ? OR meaning_vi LIKE ?',
      whereArgs: [q, q, q],
      orderBy: 'sort_order ASC',
    );
    return rows.map(KanjiItem.fromMap).toList();
  }

  Future<List<VocabItem>> getVocabularies({
    int? lessonNumber,
    String? search,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (lessonNumber != null) {
      whereParts.add('lesson_number = ?');
      args.add(lessonNumber);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim()}%';
      whereParts.add(
        '(word LIKE ? OR reading LIKE ? OR romaji LIKE ? OR meaning_vi LIKE ?)',
      );
      args.addAll([q, q, q, q]);
    }

    final rows = await db.query(
      'vocabularies',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    return rows.map(VocabItem.fromMap).toList();
  }

  Future<List<GrammarItem>> getGrammars({int? lessonNumber}) async {
    final db = await database;
    final rows = await db.query(
      'grammars',
      where: lessonNumber != null ? 'lesson_number = ?' : null,
      whereArgs: lessonNumber != null ? [lessonNumber] : null,
      orderBy: 'sort_order ASC',
    );
    return rows.map(GrammarItem.fromMap).toList();
  }

  Future<Map<String, SrsCardRecord>> getSrsCardMap(String itemType) async {
    final db = await database;
    final rows = await db.query(
      'srs_cards',
      where: 'item_type = ?',
      whereArgs: [itemType],
    );
    return {
      for (final row in rows)
        row['item_id'] as String: SrsCardRecord.fromDb(row),
    };
  }

  Future<List<StudyQueueItem>> getStudyQueue({
    required String itemType,
    int newLimit = 10,
    int? lessonNumber,
    bool dueOnly = false,
  }) async {
    final now = DateTime.now().toUtc();
    final cardMap = await getSrsCardMap(itemType);

    final dueQueue = <StudyQueueItem>[];
    final newQueue = <StudyQueueItem>[];

    if (itemType == 'vocab') {
      final items = await getVocabularies(lessonNumber: lessonNumber);
      for (final item in items) {
        final existing = cardMap[item.id];
        if (existing == null) {
          if (!dueOnly && newQueue.length < newLimit) {
            newQueue.add(
              StudyQueueItem(
                itemType: 'vocab',
                itemId: item.id,
                scheduleState: SrsScheduleState.initial(),
                vocab: item,
              ),
            );
          }
        } else if (existing.dueAt == null || !existing.dueAt!.isAfter(now)) {
          dueQueue.add(
            StudyQueueItem(
              itemType: 'vocab',
              itemId: item.id,
              scheduleState: existing.toScheduleState(),
              vocab: item,
            ),
          );
        }
      }
    } else if (itemType == 'kanji') {
      final items = await getKanjis();
      for (final item in items) {
        final existing = cardMap[item.id];
        if (existing == null) {
          if (!dueOnly && newQueue.length < newLimit) {
            newQueue.add(
              StudyQueueItem(
                itemType: 'kanji',
                itemId: item.id,
                scheduleState: SrsScheduleState.initial(),
                kanji: item,
              ),
            );
          }
        } else if (existing.dueAt == null || !existing.dueAt!.isAfter(now)) {
          dueQueue.add(
            StudyQueueItem(
              itemType: 'kanji',
              itemId: item.id,
              scheduleState: existing.toScheduleState(),
              kanji: item,
            ),
          );
        }
      }
    }

    return [...dueQueue, ...newQueue];
  }

  Future<SrsScheduleState> recordReview({
    required String itemType,
    required String itemId,
    required SrsScheduleState currentState,
    required SrsRating rating,
    int studySeconds = 6,
    DateTime? now,
  }) async {
    final reviewTime = (now ?? DateTime.now()).toUtc();
    final nextState = _scheduler.schedule(
      currentState,
      rating,
      now: reviewTime,
    );
    final isNewCard = currentState.reps == 0;
    final isCorrect = rating != SrsRating.again;
    final localDate = _formatDate(reviewTime.toLocal());
    final db = await database;

    await db.transaction((txn) async {
      await txn.insert('srs_cards', {
        'item_type': itemType,
        'item_id': itemId,
        'state': nextState.state,
        'stability': nextState.stability,
        'difficulty': nextState.difficulty,
        'elapsed_days': nextState.elapsedDays,
        'scheduled_days': nextState.scheduledDays,
        'reps': nextState.reps,
        'lapses': nextState.lapses,
        'due_at': nextState.dueAt?.toIso8601String(),
        'last_reviewed_at': nextState.lastReviewedAt?.toIso8601String(),
        'client_updated_at': reviewTime.toIso8601String(),
        'is_dirty': 1,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.insert('review_logs', {
        'item_type': itemType,
        'item_id': itemId,
        'rating': rating.value,
        'state_before': currentState.state,
        'state_after': nextState.state,
        'stability_after': nextState.stability,
        'difficulty_after': nextState.difficulty,
        'scheduled_days': nextState.scheduledDays,
        'client_log_uuid': _uuid.v4(),
        'study_date': localDate,
        'reviewed_at': reviewTime.toIso8601String(),
        'is_synced': 0,
      });

      final existingStats = await txn.query(
        'daily_stats',
        where: 'study_date = ?',
        whereArgs: [localDate],
      );

      if (existingStats.isEmpty) {
        await txn.insert('daily_stats', {
          'study_date': localDate,
          'reviews_count': 1,
          'new_cards_count': isNewCard ? 1 : 0,
          'correct_count': isCorrect ? 1 : 0,
          'study_seconds': studySeconds,
          'client_updated_at': reviewTime.toIso8601String(),
          'is_dirty': 1,
        });
      } else {
        final prev = existingStats.first;
        await txn.update(
          'daily_stats',
          {
            'reviews_count': (prev['reviews_count'] as int) + 1,
            'new_cards_count':
                (prev['new_cards_count'] as int) + (isNewCard ? 1 : 0),
            'correct_count':
                (prev['correct_count'] as int) + (isCorrect ? 1 : 0),
            'study_seconds': (prev['study_seconds'] as int) + studySeconds,
            'client_updated_at': reviewTime.toIso8601String(),
            'is_dirty': 1,
          },
          where: 'study_date = ?',
          whereArgs: [localDate],
        );
      }
    });

    return nextState;
  }

  Future<StudyDashboardSummary> getDashboardSummary() async {
    final db = await database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final today = _formatDate(DateTime.now());

    final totalVocab =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM vocabularies'),
        ) ??
        0;
    final totalKanji =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM kanjis'),
        ) ??
        0;
    final totalKana =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM kanas'),
        ) ??
        0;
    final totalGrammar =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM grammars'),
        ) ??
        0;

    final startedVocab =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM srs_cards WHERE item_type = 'vocab'",
          ),
        ) ??
        0;
    final dueVocabCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM srs_cards WHERE item_type = 'vocab' AND (due_at IS NULL OR due_at <= ?)",
            [nowIso],
          ),
        ) ??
        0;
    final dueKanjiCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM srs_cards WHERE item_type = 'kanji' AND (due_at IS NULL OR due_at <= ?)",
            [nowIso],
          ),
        ) ??
        0;
    final masteredCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM srs_cards WHERE state = 'review' AND scheduled_days >= 7",
          ),
        ) ??
        0;

    final statRows = await db.query(
      'daily_stats',
      orderBy: 'study_date DESC',
      limit: 60,
    );
    final countsByDate = <String, int>{};
    for (final row in statRows) {
      countsByDate[row['study_date'] as String] = row['reviews_count'] as int;
    }

    final dirtyCards =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM srs_cards WHERE is_dirty = 1',
          ),
        ) ??
        0;
    final unsyncedLogs =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM review_logs WHERE is_synced = 0',
          ),
        ) ??
        0;
    final dirtyStats =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM daily_stats WHERE is_dirty = 1',
          ),
        ) ??
        0;

    return StudyDashboardSummary(
      totalVocab: totalVocab,
      totalKanji: totalKanji,
      totalKana: totalKana,
      totalGrammar: totalGrammar,
      dueVocabCount: dueVocabCount,
      dueKanjiCount: dueKanjiCount,
      newVocabAvailable: (totalVocab - startedVocab).clamp(0, totalVocab),
      masteredCount: masteredCount,
      todayReviews: countsByDate[today] ?? 0,
      streakDays: _calculateStreak(countsByDate),
      unsyncedChanges: dirtyCards + unsyncedLogs + dirtyStats,
      recentDailyReviews: countsByDate,
    );
  }

  Future<Map<String, dynamic>> buildPendingSyncPayload({String? since}) async {
    final db = await database;
    final cardRows = await db.query('srs_cards', where: 'is_dirty = 1');
    final logRows = await db.query('review_logs', where: 'is_synced = 0');
    final statRows = await db.query('daily_stats', where: 'is_dirty = 1');

    return {
      'since': ?since,
      'cards': cardRows
          .map((r) => SrsCardRecord.fromDb(r).toApiJson())
          .toList(),
      'review_logs': logRows
          .map((r) => ReviewLogRecord.fromDb(r).toApiJson())
          .toList(),
      'daily_stats': statRows
          .map((r) => DailyStatRecord.fromDb(r).toApiJson())
          .toList(),
    };
  }

  Future<void> applyServerSyncResponse(
    Map<String, dynamic> response, {
    required Map<String, dynamic> submittedPayload,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final raw
          in submittedPayload['cards'] as List<dynamic>? ?? const []) {
        final submitted = Map<String, dynamic>.from(raw as Map);
        await txn.update(
          'srs_cards',
          {'is_dirty': 0},
          where: 'item_type = ? AND item_id = ? AND client_updated_at = ? AND is_dirty = 1',
          whereArgs: [
            submitted['item_type'],
            submitted['item_id'],
            submitted['client_updated_at'],
          ],
        );
      }

      final submittedLogs =
          (submittedPayload['review_logs'] as List<dynamic>? ?? const [])
              .map(
                (raw) =>
                    Map<String, dynamic>.from(raw as Map)['client_log_uuid']
                        as String,
              )
              .toList();
      if (submittedLogs.isNotEmpty) {
        final placeholders = List.filled(submittedLogs.length, '?').join(', ');
        await txn.update(
          'review_logs',
          {'is_synced': 1},
          where: 'client_log_uuid IN ($placeholders) AND is_synced = 0',
          whereArgs: submittedLogs,
        );
      }

      for (final raw
          in submittedPayload['daily_stats'] as List<dynamic>? ?? const []) {
        final submitted = Map<String, dynamic>.from(raw as Map);
        await txn.update(
          'daily_stats',
          {'is_dirty': 0},
          where: 'study_date = ? AND client_updated_at = ? AND is_dirty = 1',
          whereArgs: [submitted['study_date'], submitted['client_updated_at']],
        );
      }

      final serverCards = (response['cards'] as List<dynamic>? ?? const []);
      for (final raw in serverCards) {
        final card = Map<String, dynamic>.from(raw as Map);
        final localRows = await txn.query(
          'srs_cards',
          where: 'item_type = ? AND item_id = ?',
          whereArgs: [card['item_type'], card['item_id']],
          limit: 1,
        );
        if (localRows.isNotEmpty) {
          final local = localRows.first;
          final localUpdatedAt = DateTime.tryParse(
            local['client_updated_at'] as String? ?? '',
          );
          final serverUpdatedAt = DateTime.tryParse(
            card['client_updated_at'] as String? ?? '',
          );
          if (localUpdatedAt != null &&
              serverUpdatedAt != null &&
              localUpdatedAt.isAfter(serverUpdatedAt)) {
            continue;
          }
        }
        await txn.insert('srs_cards', {
          'item_type': card['item_type'],
          'item_id': card['item_id'],
          'state': card['state'],
          'stability': (card['stability'] as num).toDouble(),
          'difficulty': (card['difficulty'] as num).toDouble(),
          'elapsed_days': (card['elapsed_days'] as num?)?.toInt() ?? 0,
          'scheduled_days': (card['scheduled_days'] as num?)?.toInt() ?? 0,
          'reps': (card['reps'] as num?)?.toInt() ?? 0,
          'lapses': (card['lapses'] as num?)?.toInt() ?? 0,
          'due_at': card['due_at'],
          'last_reviewed_at': card['last_reviewed_at'],
          'client_updated_at':
              card['client_updated_at'] ??
              DateTime.now().toUtc().toIso8601String(),
          'is_dirty': 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final serverStats =
          (response['daily_stats'] as List<dynamic>? ?? const []);
      for (final raw in serverStats) {
        final stat = Map<String, dynamic>.from(raw as Map);
        final dateStr = (stat['study_date'] as String).split('T').first;
        final localRows = await txn.query(
          'daily_stats',
          where: 'study_date = ?',
          whereArgs: [dateStr],
          limit: 1,
        );
        if (localRows.isNotEmpty) {
          final local = localRows.first;
          final localUpdatedAt = DateTime.tryParse(
            local['client_updated_at'] as String? ?? '',
          );
          final serverUpdatedAt = DateTime.tryParse(
            stat['client_updated_at'] as String? ?? '',
          );
          if (localUpdatedAt != null &&
              serverUpdatedAt != null &&
              localUpdatedAt.isAfter(serverUpdatedAt)) {
            continue;
          }
        }
        await txn.insert('daily_stats', {
          'study_date': dateStr,
          'reviews_count': (stat['reviews_count'] as num?)?.toInt() ?? 0,
          'new_cards_count': (stat['new_cards_count'] as num?)?.toInt() ?? 0,
          'correct_count': (stat['correct_count'] as num?)?.toInt() ?? 0,
          'study_seconds': (stat['study_seconds'] as num?)?.toInt() ?? 0,
          'client_updated_at':
              stat['client_updated_at'] ??
              DateTime.now().toUtc().toIso8601String(),
          'is_dirty': 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> resetStudyProgress() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('srs_cards');
      await txn.delete('review_logs');
      await txn.delete('daily_stats');
    });
  }

  int _calculateStreak(Map<String, int> countsByDate) {
    var streak = 0;
    var cursor = DateTime.now();
    if ((countsByDate[_formatDate(cursor)] ?? 0) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while ((countsByDate[_formatDate(cursor)] ?? 0) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
