import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/grammar_item.dart';
import '../providers/app_providers.dart';
import 'vocab_quiz_screen.dart';

class GrammarScreen extends ConsumerWidget {
  const GrammarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(child: Text('Chưa có mẫu ngữ pháp nào.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
                      child: Text('Bài ${g.lessonNumber} • ${g.titleVi}'),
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
          );
        },
      ),
    );
  }
}
