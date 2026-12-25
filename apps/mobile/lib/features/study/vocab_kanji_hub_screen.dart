import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/jlpt_level_picker.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/local/app_database.dart';
import '../../data/models/kanji_item.dart';
import '../../data/models/vocab_item.dart';
import '../providers/app_providers.dart';
import 'flashcard_session_screen.dart';
import 'kanji_detail_sheet.dart';
import 'topic_preview_screen.dart';

class VocabKanjiHubScreen extends ConsumerStatefulWidget {
  const VocabKanjiHubScreen({super.key});

  @override
  ConsumerState<VocabKanjiHubScreen> createState() => _VocabKanjiHubScreenState();
}

class _VocabKanjiHubScreenState extends ConsumerState<VocabKanjiHubScreen> {
  String _mode = 'vocab';
  bool _topicView = true;
  String _search = '';
  int? _selectedLesson;
  String? _selectedKanjiTopic;
  String? _expandedVocabId;
  Timer? _searchDebounce;
  String? _topicsCacheKey;
  Future<List<TopicProgressSummary>>? _topicsFuture;
  String? _vocabCacheKey;
  Future<List<VocabItem>>? _vocabFuture;
  String? _kanjiCacheKey;
  Future<List<KanjiItem>>? _kanjiFuture;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<List<TopicProgressSummary>> _cachedTopics(
    AppDatabase db,
    String mode,
    String level,
  ) {
    final key = '$mode|$level';
    if (_topicsCacheKey != key || _topicsFuture == null) {
      _topicsCacheKey = key;
      _topicsFuture = db.getTopicSummaries(mode, jlptLevel: level);
    }
    return _topicsFuture!;
  }

  Future<List<VocabItem>> _cachedVocabs(AppDatabase db, String level) {
    final key = '$level|$_selectedLesson|$_search';
    if (_vocabCacheKey != key || _vocabFuture == null) {
      _vocabCacheKey = key;
      _vocabFuture = db.getVocabularies(
        lessonNumber: _selectedLesson,
        search: _search,
        jlptLevel: level,
      );
    }
    return _vocabFuture!;
  }

  Future<List<KanjiItem>> _cachedKanjis(AppDatabase db, String level) {
    final key = '$level|$_selectedKanjiTopic|$_search';
    if (_kanjiCacheKey != key || _kanjiFuture == null) {
      _kanjiCacheKey = key;
      _kanjiFuture = db.getKanjis(
        search: _search,
        topic: _selectedKanjiTopic,
        jlptLevel: level,
      );
    }
    return _kanjiFuture!;
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 180), () {
      if (!mounted || _search == value) return;
      setState(() => _search = value);
    });
  }

  Future<void> _startSrsSession(
    String itemType, {
    int? lessonNumber,
    String? topic,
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
    if (!mounted) return;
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
          title: title ?? (itemType == 'vocab' ? 'Ôn Từ vựng SRS' : 'Ôn Kanji SRS'),
          queue: queue,
        ),
      ),
    );
  }

  Future<void> _openPreviewSession(
    String itemType,
    TopicProgressSummary t,
    String level,
  ) async {
    final db = ref.read(appDatabaseProvider);
    if (itemType == 'vocab') {
      final vocabs = await db.getVocabularies(
        lessonNumber: t.lessonNumber,
        topic: t.lessonNumber == null ? t.topic : null,
        jlptLevel: level,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TopicPreviewScreen(
            itemType: 'vocab',
            topic: t.topic,
            lessonNumber: t.lessonNumber,
            vocabs: vocabs,
          ),
        ),
      );
    } else {
      final kanjis = await db.getKanjis(topic: t.topic, jlptLevel: level);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TopicPreviewScreen(
            itemType: 'kanji',
            topic: t.topic,
            kanjis: kanjis,
          ),
        ),
      );
    }
  }

  Future<void> _startWeakSession() async {
    final level = ref.read(appSettingsProvider).preferredLevel;
    final queue = await ref
        .read(appDatabaseProvider)
        .getWeakStudyQueue(limit: 15, jlptLevel: level);
    if (!mounted) return;
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chưa có thẻ hay quên ở cấp độ $level.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashcardSessionScreen(
          title: 'Ôn thẻ hay quên',
          queue: queue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(
      appSettingsProvider.select((s) => s.preferredLevel),
      (prev, next) {
        if (prev != next && mounted) {
          setState(() {
            _selectedLesson = null;
            _selectedKanjiTopic = null;
          });
        }
      },
    );
    final db = ref.watch(appDatabaseProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final settings = ref.watch(appSettingsProvider);
    final level = settings.preferredLevel;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Từ vựng & Kanji $level'),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: JlptLevelPill(compact: true),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: Icon(
                _topicView ? Icons.list_alt_rounded : Icons.grid_view_rounded,
                size: 16,
              ),
              label: Text(_topicView ? 'Danh sách' : 'Chủ đề'),
              onPressed: () => setState(() => _topicView = !_topicView),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight),
              ),
              child: Row(
                children: [
                  _HubSegmentBtn(
                    label: 'Từ vựng $level',
                    selected: _mode == 'vocab',
                    onTap: () => setState(() => _mode = 'vocab'),
                  ),
                  _HubSegmentBtn(
                    label: 'Chữ Kanji $level',
                    selected: _mode == 'kanji',
                    onTap: () => setState(() => _mode = 'kanji'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: PressableScale(
              onTap: () => _startSrsSession(_mode),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.sakuraAccent, Color(0xFFE66558)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.sakuraAccent.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.style_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      summaryAsync.when(
                        data: (s) => _mode == 'vocab'
                            ? 'Ôn toàn bộ Từ vựng (${s.dueVocabCount} đến hạn)'
                            : 'Ôn toàn bộ Kanji (${s.dueKanjiCount} đến hạn)',
                        loading: () => 'Bắt đầu học SRS',
                        error: (_, _) => 'Bắt đầu học SRS',
                      ),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          summaryAsync.maybeWhen(
            data: (s) {
              if (s.weakCount <= 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _startWeakSession,
                    icon: const Icon(Icons.replay_circle_filled_rounded, color: AppTheme.warmAmber),
                    label: Text(
                      'Ôn cấp tốc ${s.weakCount} thẻ hay quên',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          if (_topicView)
            Expanded(
              child: FutureBuilder<List<TopicProgressSummary>>(
                future: db.getTopicSummaries(_mode, jlptLevel: level),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final topics = snapshot.data ?? const [];
                  if (topics.isEmpty) {
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: JlptEmptyLevelCard(
                          level: level,
                          sectionTitle: _mode == 'vocab' ? 'từ vựng' : 'Kanji',
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: topics.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final t = topics[index];
                      final pct = t.totalCount == 0 ? 0.0 : (t.startedCount / t.totalCount).clamp(0.0, 1.0);
                      return PremiumSurfaceCard(
                        radius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryIndigo.withValues(alpha: 0.09),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      t.sampleChar,
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.topic,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          if (t.lessonNumber != null) ...[
                                            SoftBadge(label: 'Bài ${t.lessonNumber}', color: AppTheme.primaryIndigo),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            '${t.startedCount}/${t.totalCount} ${_mode == 'vocab' ? 'từ' : 'chữ'}',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (t.dueCount > 0)
                                  SoftBadge(label: '${t.dueCount} ôn', color: AppTheme.sakuraAccent),
                                IconButton(
                                  tooltip: settings.pinnedItems.contains('topic:$_mode:${t.topic}')
                                      ? 'Bỏ ghim khỏi Trang chủ'
                                      : 'Ghim lên Trang chủ',
                                  onPressed: () => ref
                                      .read(appSettingsProvider.notifier)
                                      .togglePin('topic:$_mode:${t.topic}'),
                                  icon: Icon(
                                    settings.pinnedItems.contains('topic:$_mode:${t.topic}')
                                        ? Icons.push_pin_rounded
                                        : Icons.push_pin_outlined,
                                    size: 20,
                                    color: settings.pinnedItems.contains('topic:$_mode:${t.topic}')
                                        ? AppTheme.sakuraAccent
                                        : AppTheme.mutedTextLight,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 6,
                                backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.08),
                                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.matchaGreen),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _openPreviewSession(_mode, t, level),
                                  child: const Text('Làm quen'),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        if (_mode == 'vocab') {
                                          _selectedLesson = t.lessonNumber;
                                        } else {
                                          _selectedKanjiTopic = t.topic;
                                        }
                                        _search = '';
                                        _topicView = false;
                                      });
                                    },
                                    child: Text(_mode == 'vocab' ? 'Xem từ' : 'Xem chữ'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.primaryIndigo,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () => _startSrsSession(
                                      _mode,
                                      lessonNumber: _mode == 'vocab' ? t.lessonNumber : null,
                                      topic: t.topic,
                                      title: t.topic,
                                    ),
                                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                    label: const Text('Học SRS'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: _mode == 'vocab'
                      ? 'Tìm từ tiếng Nhật, chủ đề hoặc nghĩa...'
                      : 'Tìm Kanji, chủ đề, âm Hán-Việt hoặc nghĩa...',
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            if (_mode == 'vocab')
              FutureBuilder<List<TopicProgressSummary>>(
                future: _cachedTopics(db, 'vocab', level),
                builder: (context, snapshot) {
                  final topics = snapshot.data ?? const [];
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        _lessonChip(null, 'Tất cả chủ đề'),
                        for (final t in topics) ...[
                          const SizedBox(width: 8),
                          _lessonChip(
                            t.lessonNumber,
                            t.lessonNumber != null ? 'Bài ${t.lessonNumber} • ${t.topic}' : t.topic,
                          ),
                        ],
                      ],
                    ),
                  );
                },
              )
            else
              FutureBuilder<List<TopicProgressSummary>>(
                future: _cachedTopics(db, 'kanji', level),
                builder: (context, snapshot) {
                  final topics = snapshot.data ?? const [];
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        _kanjiTopicChip(null, 'Tất cả chủ đề'),
                        for (final t in topics) ...[
                          const SizedBox(width: 8),
                          _kanjiTopicChip(t.topic, t.topic),
                        ],
                      ],
                    ),
                  );
                },
              ),
            Expanded(
              child: _mode == 'vocab'
                  ? FutureBuilder<List<VocabItem>>(
                      future: _cachedVocabs(db, level),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final items = snapshot.data ?? const [];
                        if (items.isEmpty) {
                          if (_search.trim().isEmpty && _selectedLesson == null) {
                            return Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(20),
                                child: JlptEmptyLevelCard(
                                  level: level,
                                  sectionTitle: 'từ vựng',
                                ),
                              ),
                            );
                          }
                          return const Center(child: Text('Không tìm thấy từ vựng phù hợp.'));
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final v = items[index];
                            final expanded = _expandedVocabId == v.id;
                            return PremiumSurfaceCard(
                              radius: 18,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              onTap: () {
                                setState(() => _expandedVocabId = expanded ? null : v.id);
                                ref.read(ttsServiceProvider).speak(v.reading);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    v.word,
                                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                                  ),
                                                ),
                                                if (settings.showFurigana && v.reading != v.word) ...[
                                                  const SizedBox(width: 8),
                                                  Flexible(
                                                    child: Text(
                                                      v.reading,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: isDark ? Colors.white60 : AppTheme.mutedTextLight,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              v.meaningVi,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.sakuraAccent,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                SoftBadge(label: v.topic, color: AppTheme.primaryIndigo),
                                                Text(
                                                  v.partOfSpeech,
                                                  style: Theme.of(context).textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton.filledTonal(
                                        icon: const Icon(Icons.volume_up_rounded),
                                        onPressed: () => ref.read(ttsServiceProvider).speak(v.reading),
                                      ),
                                    ],
                                  ),
                                  if (expanded && v.exampleJa != null) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryIndigo.withValues(alpha: 0.05),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(v.exampleJa!,
                                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.volume_up_outlined, size: 18),
                                                onPressed: () => ref.read(ttsServiceProvider).speak(v.exampleJa!),
                                              ),
                                            ],
                                          ),
                                          if (v.exampleVi != null)
                                            Text(v.exampleVi!, style: Theme.of(context).textTheme.bodySmall),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    )
                  : FutureBuilder<List<KanjiItem>>(
                      future: _cachedKanjis(db, level),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final items = snapshot.data ?? const [];
                        if (items.isEmpty) {
                          if (_search.trim().isEmpty && _selectedKanjiTopic == null) {
                            return Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(20),
                                child: JlptEmptyLevelCard(
                                  level: level,
                                  sectionTitle: 'Kanji',
                                ),
                              ),
                            );
                          }
                          return const Center(child: Text('Không tìm thấy Kanji phù hợp.'));
                        }
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final k = items[index];
                            return PremiumSurfaceCard(
                              radius: 18,
                              padding: const EdgeInsets.all(10),
                              onTap: () => showKanjiDetailSheet(context, ref, k, playlist: items),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        k.jlptLevel,
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primaryIndigo,
                                        ),
                                      ),
                                      Text(
                                        '${k.strokeCount}画',
                                        style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                                      ),
                                    ],
                                  ),
                                  Expanded(
                                    child: Center(
                                      child: Text(
                                        k.character,
                                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    k.hanViet,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.sakuraAccent,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    k.meaningVi,
                                    style: Theme.of(context).textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _lessonChip(int? lesson, String label) {
    final selected = _selectedLesson == lesson;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected
              ? Colors.white
              : (isDark ? Colors.white : AppTheme.primaryIndigo),
          fontWeight: FontWeight.w700,
        ),
      ),
      showCheckmark: false,
      selected: selected,
      backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
      selectedColor: AppTheme.primaryIndigo,
      onSelected: (_) => setState(() => _selectedLesson = lesson),
    );
  }

  Widget _kanjiTopicChip(String? topic, String label) {
    final selected = _selectedKanjiTopic == topic;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected
              ? Colors.white
              : (isDark ? Colors.white : AppTheme.primaryIndigo),
          fontWeight: FontWeight.w700,
        ),
      ),
      showCheckmark: false,
      selected: selected,
      backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
      selectedColor: AppTheme.primaryIndigo,
      onSelected: (_) => setState(() => _selectedKanjiTopic = topic),
    );
  }
}

class _HubSegmentBtn extends StatelessWidget {
  const _HubSegmentBtn({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryIndigo : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.mutedTextLight,
            ),
          ),
        ),
      ),
    );
  }
}
