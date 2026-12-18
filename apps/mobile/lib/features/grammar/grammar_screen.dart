import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/grammar_item.dart';
import '../providers/app_providers.dart';
import 'dialogue_screen.dart';
import 'jlpt_mini_test_screen.dart';
import 'sentence_builder_screen.dart';
import 'vocab_quiz_screen.dart';

class GrammarScreen extends ConsumerStatefulWidget {
  const GrammarScreen({super.key});

  @override
  ConsumerState<GrammarScreen> createState() => _GrammarScreenState();
}

class _GrammarScreenState extends ConsumerState<GrammarScreen> {
  String? _selectedTopic;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final showFurigana = ref.watch(appSettingsProvider).showFurigana;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngữ pháp N5'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: () async {
                final vocabs = await db.getVocabularies();
                if (!context.mounted || vocabs.isEmpty) return;
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => VocabQuizScreen(items: vocabs)),
                );
              },
              icon: const Icon(Icons.quiz_rounded, size: 18),
              label: const Text('Quiz N5'),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<GrammarItem>>(
        future: db.getGrammars(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allItems = snapshot.data ?? const [];
          if (allItems.isEmpty) {
            return const Center(child: Text('Chưa có mẫu ngữ pháp nào.'));
          }

          final topics = allItems
              .map((g) => g.topic ?? 'Bài ${g.lessonNumber}')
              .toSet()
              .toList();
          final items = _selectedTopic == null
              ? allItems
              : allItems.where((g) => (g.topic ?? 'Bài ${g.lessonNumber}') == _selectedTopic).toList();

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Row(
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.matchaGreen,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: () {
                        final pool = items.isNotEmpty ? items : allItems;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SentenceBuilderScreen(
                              grammars: pool,
                              topicLabel: _selectedTopic ?? 'Tất cả ngữ pháp N5',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.extension_rounded, size: 18),
                      label: const Text('Ghép câu', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const DialogueScreen()),
                      ),
                      icon: const Icon(Icons.forum_rounded, size: 18),
                      label: const Text('Hội thoại Kaiwa', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: () async {
                        final vocabs = await db.getVocabularies();
                        if (!context.mounted || vocabs.isEmpty) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => VocabQuizScreen(
                              items: vocabs,
                              listeningOnly: true,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.headphones_rounded, size: 18),
                      label: const Text('Nghe & Chọn', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: () async {
                        final vocabs = await db.getVocabularies();
                        final kanjis = await db.getKanjis();
                        if (!context.mounted || vocabs.isEmpty || kanjis.isEmpty) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JlptMiniTestScreen(
                              vocabularies: vocabs,
                              kanjis: kanjis,
                              grammars: allItems,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.school_rounded, size: 18),
                      label: const Text('Thi thử N5', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    _topicChip(null, 'Tất cả (${allItems.length})'),
                    for (final t in topics) ...[
                      const SizedBox(width: 8),
                      _topicChip(t, t),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final g = items[index];
                    return PremiumSurfaceCard(
                      padding: EdgeInsets.zero,
                      radius: 20,
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryIndigo.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${index + 1}'.padLeft(2, '0'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryIndigo,
                              ),
                            ),
                          ),
                          title: Text(
                            g.pattern,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text('${g.topic ?? 'Bài ${g.lessonNumber}'} • ${g.titleVi}'),
                          ),
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.sakuraAccent.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'Cấu trúc: ${g.formation}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.sakuraAccent,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(g.explanationVi, style: const TextStyle(height: 1.45)),
                            ),
                            const SizedBox(height: 12),
                            ...g.examples.map(
                              (ex) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryIndigo.withValues(alpha: 0.04),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(ex.ja, style: const TextStyle(fontWeight: FontWeight.w700)),
                                          if (showFurigana)
                                            Text(ex.furigana, style: Theme.of(context).textTheme.bodySmall),
                                          const SizedBox(height: 3),
                                          Text(ex.vi, style: TextStyle(color: AppTheme.mutedTextLight)),
                                        ],
                                      ),
                                    ),
                                    IconButton.filledTonal(
                                      onPressed: () => ref.read(ttsServiceProvider).speak(ex.ja),
                                      icon: const Icon(Icons.volume_up_rounded, size: 18),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topicChip(String? topic, String label) {
    final selected = _selectedTopic == topic;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(color: selected ? Colors.white : null, fontWeight: FontWeight.w700),
      ),
      showCheckmark: false,
      selected: selected,
      selectedColor: AppTheme.primaryIndigo,
      onSelected: (_) => setState(() => _selectedTopic = topic),
    );
  }
}
