import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/gamification/gamification_engine.dart';
import '../../core/srs/fsrs_scheduler.dart';
import '../models/dialogue_item.dart';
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

class TopicProgressSummary {
  const TopicProgressSummary({
    required this.topic,
    this.lessonNumber,
    required this.totalCount,
    required this.startedCount,
    required this.dueCount,
    required this.sampleChar,
  });

  final String topic;
  final int? lessonNumber;
  final int totalCount;
  final int startedCount;
  final int dueCount;
  final String sampleChar;
}

class AppDatabase {
  AppDatabase({
    this._factory,
    this._customPath,
    FsrsScheduler? scheduler,
  }) : _scheduler = scheduler ?? const FsrsScheduler();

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
        version: 5,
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
        topic TEXT,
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
        topic TEXT,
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

    await db.execute('''
      CREATE TABLE dialogues (
        id TEXT PRIMARY KEY,
        lesson_number INTEGER NOT NULL,
        topic TEXT NOT NULL,
        title_vi TEXT NOT NULL,
        context_vi TEXT NOT NULL,
        jlpt_level TEXT NOT NULL,
        key_pattern TEXT NOT NULL,
        lines TEXT NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');

    await _createIndexes(db);
  }

  Future<void> _createIndexes(Database db) async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS kanjis_level_sort_idx ON kanjis(jlpt_level, sort_order)',
      'CREATE INDEX IF NOT EXISTS kanjis_level_topic_idx ON kanjis(jlpt_level, topic)',
      'CREATE INDEX IF NOT EXISTS vocabs_level_sort_idx ON vocabularies(jlpt_level, sort_order)',
      'CREATE INDEX IF NOT EXISTS vocabs_level_topic_idx ON vocabularies(jlpt_level, topic)',
      'CREATE INDEX IF NOT EXISTS vocabs_level_lesson_idx ON vocabularies(jlpt_level, lesson_number)',
      'CREATE INDEX IF NOT EXISTS grammars_level_sort_idx ON grammars(jlpt_level, sort_order)',
      'CREATE INDEX IF NOT EXISTS grammars_level_topic_idx ON grammars(jlpt_level, topic)',
      'CREATE INDEX IF NOT EXISTS dialogues_level_sort_idx ON dialogues(jlpt_level, sort_order)',
      'CREATE INDEX IF NOT EXISTS srs_cards_dirty_idx ON srs_cards(is_dirty)',
      'CREATE INDEX IF NOT EXISTS srs_cards_mastered_idx ON srs_cards(state, scheduled_days)',
      'CREATE INDEX IF NOT EXISTS review_logs_synced_idx ON review_logs(is_synced)',
      'CREATE INDEX IF NOT EXISTS review_logs_study_date_idx ON review_logs(study_date)',
      'CREATE INDEX IF NOT EXISTS daily_stats_dirty_idx ON daily_stats(is_dirty)',
    ];
    for (final sql in statements) {
      await db.execute(sql);
    }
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
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE kanjis ADD COLUMN topic TEXT');
      await db.execute('ALTER TABLE grammars ADD COLUMN topic TEXT');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS dialogues (
          id TEXT PRIMARY KEY,
          lesson_number INTEGER NOT NULL,
          topic TEXT NOT NULL,
          title_vi TEXT NOT NULL,
          context_vi TEXT NOT NULL,
          jlpt_level TEXT NOT NULL,
          key_pattern TEXT NOT NULL,
          lines TEXT NOT NULL,
          sort_order INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 5) {
      await _createIndexes(db);
    }
  }

  Future<List<dynamic>> _loadBundledLevelJson(
    AssetBundle loader,
    String prefix,
  ) async {
    const suffixes = ['n5', 'n4', 'n3', 'n2', 'n1'];
    final merged = <dynamic>[];
    for (final suffix in suffixes) {
      try {
        final raw = await loader.loadString('assets/datasets/${prefix}_$suffix.json');
        merged.addAll(jsonDecode(raw) as List<dynamic>);
      } catch (_) {
        // Optional level pack asset not bundled.
      }
    }
    return merged;
  }

  Future<void> ensureSeededFromAssets([AssetBundle? bundle]) async {
    final db = await database;
    final loader = bundle ?? rootBundle;
    final kanas = jsonDecode(
      await loader.loadString('assets/datasets/kana.json'),
    ) as List<dynamic>;
    final kanjis = await _loadBundledLevelJson(loader, 'kanji');
    final vocabs = await _loadBundledLevelJson(loader, 'vocab');
    final grammars = await _loadBundledLevelJson(loader, 'grammar');
    final dialogues = await _loadBundledLevelJson(loader, 'dialogues');

    final kanaCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kanas')) ?? 0;
    final kanjiCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kanjis')) ?? 0;
    final vocabCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM vocabularies')) ?? 0;
    final grammarCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM grammars')) ?? 0;
    final dialogueCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM dialogues')) ?? 0;

    final kanjiNullTopic = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kanjis WHERE topic IS NULL')) ?? 0;
    final grammarNullTopic = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM grammars WHERE topic IS NULL')) ?? 0;
    final sampleGrammar = await db.query('grammars', columns: ['examples'], limit: 1);
    final hasGrammarChunks = sampleGrammar.isNotEmpty &&
        (sampleGrammar.first['examples'] as String? ?? '').contains('"chunks"');

    if (kanaCount >= kanas.length &&
        kanjiCount >= kanjis.length &&
        vocabCount >= vocabs.length &&
        grammarCount >= grammars.length &&
        dialogueCount >= dialogues.length &&
        kanjiNullTopic == 0 &&
        grammarNullTopic == 0 &&
        hasGrammarChunks) {
      return;
    }

    await seedFromLists(
      kanas: kanas.cast<Map<String, dynamic>>(),
      kanjis: kanjis.cast<Map<String, dynamic>>(),
      vocabularies: vocabs.cast<Map<String, dynamic>>(),
      grammars: grammars.cast<Map<String, dynamic>>(),
      dialogues: dialogues.cast<Map<String, dynamic>>(),
    );
  }

  Future<void> seedFromLists({
    required List<Map<String, dynamic>> kanas,
    required List<Map<String, dynamic>> kanjis,
    required List<Map<String, dynamic>> vocabularies,
    required List<Map<String, dynamic>> grammars,
    List<Map<String, dynamic>>? dialogues,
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
          'topic': item['topic'],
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
          'topic': item['topic'],
          'pattern': item['pattern'],
          'title_vi': item['title_vi'],
          'formation': item['formation'],
          'explanation_vi': item['explanation_vi'],
          'jlpt_level': item['jlpt_level'] ?? 'N5',
          'examples': jsonEncode(item['examples'] ?? const []),
          'sort_order': item['sort_order'] ?? (i + 1),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final dialogueRows = dialogues ?? const <Map<String, dynamic>>[];
      for (var i = 0; i < dialogueRows.length; i++) {
        final item = dialogueRows[i];
        batch.insert('dialogues', {
          'id': item['id'],
          'lesson_number': item['lesson_number'] ?? 1,
          'topic': item['topic'] ?? '',
          'title_vi': item['title_vi'] ?? '',
          'context_vi': item['context_vi'] ?? '',
          'jlpt_level': item['jlpt_level'] ?? 'N5',
          'key_pattern': item['key_pattern'] ?? '',
          'lines': jsonEncode(item['lines'] ?? const []),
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

  Future<List<KanjiItem>> getKanjis({
    String? search,
    String? topic,
    String? jlptLevel,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (jlptLevel != null && jlptLevel.isNotEmpty) {
      whereParts.add('jlpt_level = ?');
      args.add(jlptLevel);
    }
    if (topic != null && topic.isNotEmpty) {
      whereParts.add('topic = ?');
      args.add(topic);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim()}%';
      whereParts.add('(character LIKE ? OR han_viet LIKE ? OR meaning_vi LIKE ? OR topic LIKE ?)');
      args.addAll([q, q, q, q]);
    }

    final rows = await db.query(
      'kanjis',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    return rows.map(KanjiItem.fromMap).toList();
  }

  Future<List<VocabItem>> getVocabularies({
    int? lessonNumber,
    String? topic,
    String? search,
    String? jlptLevel,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (jlptLevel != null && jlptLevel.isNotEmpty) {
      whereParts.add('jlpt_level = ?');
      args.add(jlptLevel);
    }
    if (lessonNumber != null) {
      whereParts.add('lesson_number = ?');
      args.add(lessonNumber);
    }
    if (topic != null && topic.isNotEmpty) {
      whereParts.add('topic = ?');
      args.add(topic);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim()}%';
      whereParts.add(
        '(word LIKE ? OR reading LIKE ? OR romaji LIKE ? OR meaning_vi LIKE ? OR topic LIKE ?)',
      );
      args.addAll([q, q, q, q, q]);
    }

    final rows = await db.query(
      'vocabularies',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    return rows.map(VocabItem.fromMap).toList();
  }

  Future<List<GrammarItem>> getGrammars({
    int? lessonNumber,
    String? topic,
    String? jlptLevel,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];
    if (jlptLevel != null && jlptLevel.isNotEmpty) {
      whereParts.add('jlpt_level = ?');
      args.add(jlptLevel);
    }
    if (lessonNumber != null) {
      whereParts.add('lesson_number = ?');
      args.add(lessonNumber);
    }
    if (topic != null && topic.isNotEmpty) {
      whereParts.add('topic = ?');
      args.add(topic);
    }
    final rows = await db.query(
      'grammars',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    return rows.map(GrammarItem.fromMap).toList();
  }

  Future<List<DialogueItem>> getDialogues({String? jlptLevel}) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];
    if (jlptLevel != null && jlptLevel.isNotEmpty) {
      whereParts.add('jlpt_level = ?');
      args.add(jlptLevel);
    }
    final rows = await db.query(
      'dialogues',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    if (rows.isNotEmpty) {
      return rows.map(DialogueItem.fromMap).toList();
    }
    final bundled = await DialogueItem.loadFromAssets();
    if (jlptLevel == null || jlptLevel.isEmpty) return bundled;
    return bundled.where((d) => d.jlptLevel == jlptLevel).toList();
  }

  Future<List<VocabItem>> getVocabulariesForKanji(
    String character, {
    int limit = 8,
  }) async {
    final db = await database;
    final q = '%$character%';
    final rows = await db.query(
      'vocabularies',
      where: 'word LIKE ? OR kanji_refs LIKE ?',
      whereArgs: [q, q],
      orderBy: 'sort_order ASC',
      limit: limit,
    );
    return rows.map(VocabItem.fromMap).toList();
  }

  Future<List<TopicProgressSummary>> getTopicSummaries(
    String itemType, {
    String? jlptLevel,
  }) async {
    final now = DateTime.now().toUtc();
    final cardMap = await getSrsCardMap(itemType);
    final grouped = <String, _MutableTopicSummary>{};

    if (itemType == 'vocab') {
      final items = await getVocabularies(jlptLevel: jlptLevel);
      for (final item in items) {
        final g = grouped.putIfAbsent(
          item.topic,
          () => _MutableTopicSummary(
            topic: item.topic,
            lessonNumber: item.lessonNumber,
            sampleChar: String.fromCharCodes(item.word.runes.take(2)),
          ),
        );
        g.totalCount++;
        final card = cardMap[item.id];
        if (card != null) {
          g.startedCount++;
          if (card.dueAt == null || !card.dueAt!.isAfter(now)) {
            g.dueCount++;
          }
        }
      }
    } else {
      final items = await getKanjis(jlptLevel: jlptLevel);
      for (final item in items) {
        final t = item.topic ?? 'Khác';
        final g = grouped.putIfAbsent(
          t,
          () => _MutableTopicSummary(
            topic: t,
            sampleChar: item.character,
          ),
        );
        g.totalCount++;
        final card = cardMap[item.id];
        if (card != null) {
          g.startedCount++;
          if (card.dueAt == null || !card.dueAt!.isAfter(now)) {
            g.dueCount++;
          }
        }
      }
    }

    return grouped.values.map((g) => g.toImmutable()).toList();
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
    String? topic,
    String? jlptLevel,
    bool dueOnly = false,
  }) async {
    final now = DateTime.now().toUtc();
    final cardMap = await getSrsCardMap(itemType);

    final dueQueue = <StudyQueueItem>[];
    final newQueue = <StudyQueueItem>[];

    if (itemType == 'vocab') {
      final items = await getVocabularies(
        lessonNumber: lessonNumber,
        topic: topic,
        jlptLevel: jlptLevel,
      );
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
      final items = await getKanjis(topic: topic, jlptLevel: jlptLevel);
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

  Future<List<StudyQueueItem>> getWeakStudyQueue({
    int limit = 15,
    String? jlptLevel,
  }) async {
    final db = await database;
    final weakRows = await db.query(
      'srs_cards',
      where:
          "item_type IN ('vocab', 'kanji') AND (lapses > 0 OR state = 'relearning' OR (reps > 0 AND difficulty >= 6.5))",
      orderBy: 'lapses DESC, difficulty DESC',
      limit: limit * 2,
    );
    if (weakRows.isEmpty) return const [];

    final vocabs = {
      for (final v in await getVocabularies(jlptLevel: jlptLevel)) v.id: v,
    };
    final kanjis = {
      for (final k in await getKanjis(jlptLevel: jlptLevel)) k.id: k,
    };
    final queue = <StudyQueueItem>[];

    for (final row in weakRows) {
      if (queue.length >= limit) break;
      final card = SrsCardRecord.fromDb(row);
      if (card.itemType == 'vocab') {
        final v = vocabs[card.itemId];
        if (v == null) continue;
        queue.add(
          StudyQueueItem(
            itemType: 'vocab',
            itemId: card.itemId,
            scheduleState: card.toScheduleState(),
            vocab: v,
          ),
        );
      } else if (card.itemType == 'kanji') {
        final k = kanjis[card.itemId];
        if (k == null) continue;
        queue.add(
          StudyQueueItem(
            itemType: 'kanji',
            itemId: card.itemId,
            scheduleState: card.toScheduleState(),
            kanji: k,
          ),
        );
      }
    }
    return queue;
  }

  Future<GamificationSnapshot> getGamificationSnapshot({
    int bonusXp = 0,
    int? streakOverride,
    int? masteredOverride,
  }) async {
    final db = await database;
    final summary = await getDashboardSummary();
    final statRows = await db.query('daily_stats');
    var totalReviews = 0;
    var srsXp = 0;
    for (final row in statRows) {
      final reviews = (row['reviews_count'] as num?)?.toInt() ?? 0;
      final correct = ((row['correct_count'] as num?)?.toInt() ?? 0).clamp(0, reviews);
      final lapsed = (reviews - correct).clamp(0, reviews);
      totalReviews += reviews;
      srsXp += correct * 12 + lapsed * 5;
    }

    final totalXp = srsXp + bonusXp;
    final rank = GamificationSnapshot.rankForXp(totalXp);
    final rankProgress = rank.nextXp != null
        ? ((totalXp - rank.minXp) / (rank.nextXp! - rank.minXp)).clamp(0.0, 1.0)
        : 1.0;
    final xpToNext = rank.nextXp != null ? (rank.nextXp! - totalXp).clamp(0, 999999) : 0;

    final vocabTopics = await getTopicSummaries('vocab');
    final kanjiTopics = await getTopicSummaries('kanji');
    final completedTopics = [...vocabTopics, ...kanjiTopics]
        .where((t) => t.totalCount > 0 && t.startedCount >= t.totalCount)
        .length;

    final streak = streakOverride ?? summary.streakDays;
    final mastered = masteredOverride ?? summary.masteredCount;

    final badges = [
      HankoBadge(
        id: 'first_step',
        title: 'Khởi hành',
        stampChar: '初',
        description: 'Hoàn thành lượt ôn tập SRS đầu tiên',
        unlocked: totalReviews >= 1,
        progressText: '${totalReviews.clamp(0, 1)}/1 thẻ',
      ),
      HankoBadge(
        id: 'streak_3',
        title: 'Giữ lửa',
        stampChar: '火',
        description: 'Duy trì chuỗi học 3 ngày liên tiếp',
        unlocked: streak >= 3,
        progressText: '${streak.clamp(0, 3)}/3 ngày',
      ),
      HankoBadge(
        id: 'streak_7',
        title: 'Bền bỉ',
        stampChar: '七',
        description: 'Duy trì chuỗi học 7 ngày liên tiếp',
        unlocked: streak >= 7,
        progressText: '${streak.clamp(0, 7)}/7 ngày',
      ),
      HankoBadge(
        id: 'master_25',
        title: 'Tinh thông',
        stampChar: '極',
        description: 'Thuộc vững từ 25 thẻ SRS trở lên',
        unlocked: mastered >= 25,
        progressText: '${mastered.clamp(0, 25)}/25 thẻ',
      ),
      HankoBadge(
        id: 'topic_1',
        title: 'Trọn chủ đề',
        stampChar: '満',
        description: 'Học qua toàn bộ 1 chủ đề Từ vựng hoặc Kanji',
        unlocked: completedTopics >= 1,
        progressText: '${completedTopics.clamp(0, 1)}/1 chủ đề',
      ),
      HankoBadge(
        id: 'topic_3',
        title: 'Bậc thầy',
        stampChar: '達',
        description: 'Hoàn thành từ 3 chủ đề trở lên',
        unlocked: completedTopics >= 3,
        progressText: '${completedTopics.clamp(0, 3)}/3 chủ đề',
      ),
    ];

    return GamificationSnapshot(
      totalXp: totalXp,
      srsXp: srsXp,
      bonusXp: bonusXp,
      rank: rank,
      rankProgress: rankProgress,
      xpToNext: xpToNext,
      completedTopicsCount: completedTopics,
      badges: badges,
    );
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

  Future<Map<String, ({int vocab, int kanji, int grammar})>>
      getLevelContentCounts() async {
    final db = await database;
    final counts = <String, ({int vocab, int kanji, int grammar})>{};

    Future<Map<String, int>> groupTable(String table) async {
      final rows = await db.rawQuery(
        'SELECT jlpt_level, COUNT(*) as cnt FROM $table GROUP BY jlpt_level',
      );
      return {
        for (final r in rows)
          (r['jlpt_level'] as String? ?? 'N5'): (r['cnt'] as num?)?.toInt() ?? 0,
      };
    }

    final voc = await groupTable('vocabularies');
    final kan = await groupTable('kanjis');
    final gra = await groupTable('grammars');
    final levels = {...voc.keys, ...kan.keys, ...gra.keys, 'N5', 'N4', 'N3', 'N2', 'N1'};
    for (final lvl in levels) {
      counts[lvl] = (
        vocab: voc[lvl] ?? 0,
        kanji: kan[lvl] ?? 0,
        grammar: gra[lvl] ?? 0,
      );
    }
    return counts;
  }

  Future<StudyDashboardSummary> getDashboardSummary({String? jlptLevel}) async {
    final db = await database;
    final today = _formatDate(DateTime.now());

    final results = await Future.wait([
      getVocabularies(jlptLevel: jlptLevel),
      getKanjis(jlptLevel: jlptLevel),
      getGrammars(jlptLevel: jlptLevel),
      getSrsCardMap('vocab'),
      getSrsCardMap('kanji'),
      db.rawQuery('SELECT COUNT(*) FROM kanas'),
      db.query('daily_stats', orderBy: 'study_date DESC', limit: 60),
      db.rawQuery('SELECT COUNT(*) FROM srs_cards WHERE is_dirty = 1'),
      db.rawQuery('SELECT COUNT(*) FROM review_logs WHERE is_synced = 0'),
      db.rawQuery('SELECT COUNT(*) FROM daily_stats WHERE is_dirty = 1'),
    ]);

    final levelVocabs = results[0] as List<VocabItem>;
    final levelKanjis = results[1] as List<KanjiItem>;
    final levelGrammars = results[2] as List<GrammarItem>;
    final vocabMap = results[3] as Map<String, SrsCardRecord>;
    final kanjiMap = results[4] as Map<String, SrsCardRecord>;
    final totalKana = Sqflite.firstIntValue(results[5] as List<Map<String, Object?>>) ?? 0;
    final statRows = results[6] as List<Map<String, Object?>>;
    final dirtyCards = Sqflite.firstIntValue(results[7] as List<Map<String, Object?>>) ?? 0;
    final unsyncedLogs = Sqflite.firstIntValue(results[8] as List<Map<String, Object?>>) ?? 0;
    final dirtyStats = Sqflite.firstIntValue(results[9] as List<Map<String, Object?>>) ?? 0;

    final totalVocab = levelVocabs.length;
    final totalKanji = levelKanjis.length;
    final totalGrammar = levelGrammars.length;

    final vocabIds = {for (final v in levelVocabs) v.id};
    final kanjiIds = {for (final k in levelKanjis) k.id};
    final nowDt = DateTime.now().toUtc();

    final vocabCards = vocabMap.values
        .where((c) => jlptLevel == null || vocabIds.contains(c.itemId))
        .toList();
    final kanjiCards = kanjiMap.values
        .where((c) => jlptLevel == null || kanjiIds.contains(c.itemId))
        .toList();

    final startedVocab = vocabCards.length;
    final dueVocabCount = vocabCards
        .where((c) => c.dueAt == null || !c.dueAt!.isAfter(nowDt))
        .length;
    final dueKanjiCount = kanjiCards
        .where((c) => c.dueAt == null || !c.dueAt!.isAfter(nowDt))
        .length;
    final weakCount = [...vocabCards, ...kanjiCards]
        .where(
          (c) =>
              c.lapses > 0 ||
              c.state == 'relearning' ||
              (c.reps > 0 && c.difficulty >= 6.5),
        )
        .length;
    final masteredCount = [...vocabCards, ...kanjiCards]
        .where((c) => c.state == 'review' && c.scheduledDays >= 7)
        .length;

    final countsByDate = <String, int>{};
    for (final row in statRows) {
      countsByDate[row['study_date'] as String] = row['reviews_count'] as int;
    }

    return StudyDashboardSummary(
      totalVocab: totalVocab,
      totalKanji: totalKanji,
      totalKana: totalKana,
      totalGrammar: totalGrammar,
      dueVocabCount: dueVocabCount,
      dueKanjiCount: dueKanjiCount,
      weakCount: weakCount,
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

class _MutableTopicSummary {
  _MutableTopicSummary({
    required this.topic,
    this.lessonNumber,
    required this.sampleChar,
  });

  final String topic;
  final int? lessonNumber;
  final String sampleChar;
  int totalCount = 0;
  int startedCount = 0;
  int dueCount = 0;

  TopicProgressSummary toImmutable() => TopicProgressSummary(
        topic: topic,
        lessonNumber: lessonNumber,
        totalCount: totalCount,
        startedCount: startedCount,
        dueCount: dueCount,
        sampleChar: sampleChar,
      );
}
