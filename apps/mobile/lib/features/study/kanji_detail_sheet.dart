import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nihongo_flow/data/models/vocab_item.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kanji_item.dart';
import '../providers/app_providers.dart';
import 'kanji_practice_canvas.dart';

void showKanjiDetailSheet(
  BuildContext context,
  WidgetRef ref,
  KanjiItem kanji, {
  List<KanjiItem>? playlist,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryIndigo, AppTheme.indigoSoft],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      kanji.character,
                      style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kanji.hanViet,
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.sakuraAccent,
                              ),
                        ),
                        Text(
                          kanji.meaningVi,
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          children: [
                            SoftBadge(label: kanji.jlptLevel, color: AppTheme.primaryIndigo),
                            SoftBadge(label: '${kanji.strokeCount} nét', color: AppTheme.matchaGreen),
                            if (kanji.radical != null)
                              SoftBadge(label: 'Bộ ${kanji.radical}', color: AppTheme.warmAmber),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.sakuraAccent,
                      ),
                      onPressed: () {
                        final list = playlist != null && playlist.isNotEmpty
                            ? playlist
                            : [kanji];
                        final idx = list
                            .indexWhere((element) => element.id == kanji.id)
                            .clamp(0, list.length - 1);
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => KanjiPracticeCanvasScreen(
                              items: list,
                              initialIndex: idx,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.brush_rounded, size: 18),
                      label: const Text('Tập viết nét Kanji'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (kanji.onYomi.isNotEmpty || kanji.kunYomi.isNotEmpty)
                PremiumSurfaceCard(
                  radius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kanji.onYomi.isNotEmpty) Text('• Âm On: ${kanji.onYomi.join('、 ')}'),
                      if (kanji.kunYomi.isNotEmpty) Text('• Âm Kun: ${kanji.kunYomi.join('、 ')}'),
                    ],
                  ),
                ),
              if (kanji.mnemonicVi != null) ...[
                const SizedBox(height: 12),
                PremiumSurfaceCard(
                  radius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.warmAmber),
                      const SizedBox(width: 10),
                      Expanded(child: Text(kanji.mnemonicVi!)),
                    ],
                  ),
                ),
              ],
              if (kanji.examples.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Từ ghép ví dụ', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 8),
                ...kanji.examples.map(
                  (ex) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PremiumSurfaceCard(
                      radius: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      onTap: () => ref.read(ttsServiceProvider).speak(ex.word),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${ex.word} (${ex.reading})',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(ex.meaningVi, style: Theme.of(ctx).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          const Icon(Icons.volume_up_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              FutureBuilder<List<VocabItem>>(
                future: ref
                    .read(appDatabaseProvider)
                    .getVocabulariesForKanji(kanji.character, limit: 6),
                builder: (context, vocabSnap) {
                  final related = vocabSnap.data ?? const [];
                  if (related.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Text(
                        'Mạng lưới từ vựng Hán-Việt (${related.length} từ)',
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      ...related.map(
                        (v) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PremiumSurfaceCard(
                            radius: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            onTap: () =>
                                ref.read(ttsServiceProvider).speak(v.reading),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${v.word} (${v.reading})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${v.meaningVi} • ${v.jlptLevel}',
                                        style: Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.volume_up_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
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
