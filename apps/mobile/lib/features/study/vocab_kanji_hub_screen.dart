import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kanji_item.dart';
import '../../data/models/vocab_item.dart';
import '../providers/app_providers.dart';
import 'flashcard_session_screen.dart';
import 'kanji_detail_sheet.dart';

class VocabKanjiHubScreen extends ConsumerStatefulWidget {
  const VocabKanjiHubScreen({super.key});

  @override
  ConsumerState<VocabKanjiHubScreen> createState() => _VocabKanjiHubScreenState();
}

class _VocabKanjiHubScreenState extends ConsumerState<VocabKanjiHubScreen> {
  String _mode = 'vocab';
  String _search = '';
  int? _selectedLesson;
  String? _expandedVocabId;

  Future<void> _startSrsSession(String itemType) async {
    final db = ref.read(appDatabaseProvider);
    final queue = await db.getStudyQueue(
      itemType: itemType,
      newLimit: 10,
      lessonNumber: itemType == 'vocab' ? _selectedLesson : null,
    );
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashcardSessionScreen(
          title: itemType == 'vocab' ? 'Ôn Từ vựng SRS' : 'Ôn Kanji SRS',
          queue: queue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final settings = ref.watch(appSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Từ vựng & Kanji N5')),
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
                    label: 'Từ vựng N5',
                    selected: _mode == 'vocab',
                    onTap: () => setState(() => _mode = 'vocab'),
                  ),
                  _HubSegmentBtn(
                    label: 'Chữ Kanji N5',
                    selected: _mode == 'kanji',
                    onTap: () => setState(() => _mode = 'kanji'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: _mode == 'vocab'
                    ? 'Tìm từ tiếng Nhật, romaji hoặc nghĩa...'
                    : 'Tìm Kanji, âm Hán-Việt hoặc nghĩa...',
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),
          if (_mode == 'vocab')
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _lessonChip(null, 'Tất cả bài'),
                  for (var i = 1; i <= 6; i++) ...[
                    const SizedBox(width: 8),
                    _lessonChip(i, 'Bài $i'),
                  ],
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: PressableScale(
              onTap: () => _startSrsSession(_mode),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.sakuraAccent, Color(0xFFE66558)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.sakuraAccent.withValues(alpha: 0.30),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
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
                            ? 'Học / Ôn Từ vựng SRS (${s.dueVocabCount} đến hạn)'
                            : 'Học / Ôn Kanji SRS (${s.dueKanjiCount} đến hạn)',
                        loading: () => 'Bắt đầu học SRS',
                        error: (_, _) => 'Bắt đầu học SRS',
                      ),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _mode == 'vocab'
                ? FutureBuilder<List<VocabItem>>(
                    future: db.getVocabularies(lessonNumber: _selectedLesson, search: _search),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final items = snapshot.data ?? const [];
                      if (items.isEmpty) {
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
                                          Row(
                                            children: [
                                              SoftBadge(label: 'Bài ${v.lessonNumber}', color: AppTheme.primaryIndigo),
                                              const SizedBox(width: 6),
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
                    future: db.getKanjis(search: _search),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final items = snapshot.data ?? const [];
                      if (items.isEmpty) {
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
                            onTap: () => showKanjiDetailSheet(context, ref, k),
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
      ),
    );
  }

  Widget _lessonChip(int? lesson, String label) {
    final selected = _selectedLesson == lesson;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(color: selected ? Colors.white : null, fontWeight: FontWeight.w700),
      ),
      showCheckmark: false,
      selected: selected,
      selectedColor: AppTheme.primaryIndigo,
      onSelected: (_) => setState(() => _selectedLesson = lesson),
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
