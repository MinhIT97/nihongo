import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kanji_item.dart';
import '../../data/models/vocab_item.dart';
import '../providers/app_providers.dart';
import 'flashcard_session_screen.dart';

/// Step 1 non-graded preview deck so learners get familiar with words/Kanji before SRS grading.
class TopicPreviewScreen extends ConsumerStatefulWidget {
  const TopicPreviewScreen({
    super.key,
    required this.itemType,
    required this.topic,
    this.lessonNumber,
    this.vocabs = const [],
    this.kanjis = const [],
  });

  final String itemType; // vocab | kanji
  final String topic;
  final int? lessonNumber;
  final List<VocabItem> vocabs;
  final List<KanjiItem> kanjis;

  @override
  ConsumerState<TopicPreviewScreen> createState() => _TopicPreviewScreenState();
}

class _TopicPreviewScreenState extends ConsumerState<TopicPreviewScreen> {
  int _index = 0;

  int get _total =>
      widget.itemType == 'vocab' ? widget.vocabs.length : widget.kanjis.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakCurrent());
  }

  void _speakCurrent() {
    if (!mounted || _total == 0) return;
    final tts = ref.read(ttsServiceProvider);
    if (widget.itemType == 'vocab') {
      tts.speak(widget.vocabs[_index].reading, rate: 0.48);
    } else {
      final k = widget.kanjis[_index];
      tts.speak(k.examples.isNotEmpty ? k.examples.first.word : k.character, rate: 0.48);
    }
  }

  Future<void> _goToSrsSession() async {
    final db = ref.read(appDatabaseProvider);
    final level = ref.read(appSettingsProvider).preferredLevel;
    final queue = await db.getStudyQueue(
      itemType: widget.itemType,
      newLimit: 12,
      lessonNumber: widget.lessonNumber,
      topic: widget.topic,
      jlptLevel: level,
    );
    if (!mounted) return;
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tất cả thẻ trong chủ đề này đã hoàn thành hôm nay!')),
      );
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => FlashcardSessionScreen(
          title: widget.topic,
          queue: queue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_total == 0) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.topic)),
        body: const Center(child: Text('Chưa có thẻ trong chủ đề này.')),
      );
    }

    final progress = (_index + 1) / _total;
    final vocab = widget.itemType == 'vocab' ? widget.vocabs[_index] : null;
    final kanji = widget.itemType == 'kanji' ? widget.kanjis[_index] : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('Làm quen • ${widget.topic}'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: SoftBadge(
                label: '${_index + 1}/$_total',
                color: AppTheme.matchaGreen,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Column(
            children: [
              Row(
                children: const [
                  SoftBadge(
                    label: 'BƯỚC 1 • KHÔNG CHẤM ĐIỂM',
                    color: AppTheme.matchaGreen,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Nghe & xem nghĩa trước khi ôn SRS',
                      style: TextStyle(fontSize: 12, color: AppTheme.mutedTextLight),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.08),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.matchaGreen),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: PremiumSurfaceCard(
                      radius: 26,
                      padding: const EdgeInsets.all(22),
                      child: vocab != null
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  vocab.word,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (vocab.reading != vocab.word) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    vocab.reading,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.mutedTextLight,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  vocab.romaji,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.mutedTextLight,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  vocab.meaningVi,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.sakuraAccent,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.tonalIcon(
                                  onPressed: _speakCurrent,
                                  icon: const Icon(Icons.volume_up_rounded),
                                  label: const Text('Nghe phát âm'),
                                ),
                                if (vocab.exampleJa != null &&
                                    vocab.exampleJa!.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryIndigo.withValues(alpha: 0.05),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          vocab.exampleJa!,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        if (vocab.exampleFurigana != null)
                                          Text(
                                            vocab.exampleFurigana!,
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        if (vocab.exampleVi != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            vocab.exampleVi!,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.matchaGreen,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  kanji!.character,
                                  style: const TextStyle(
                                    fontSize: 64,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${kanji.hanViet} — ${kanji.meaningVi}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.sakuraAccent,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (kanji.onYomi.isNotEmpty)
                                      SoftBadge(
                                        label: 'On: ${kanji.onYomi.join('・')}',
                                        color: AppTheme.primaryIndigo,
                                      ),
                                    if (kanji.kunYomi.isNotEmpty)
                                      SoftBadge(
                                        label: 'Kun: ${kanji.kunYomi.join('・')}',
                                        color: AppTheme.matchaGreen,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                FilledButton.tonalIcon(
                                  onPressed: _speakCurrent,
                                  icon: const Icon(Icons.volume_up_rounded),
                                  label: const Text('Nghe ví dụ'),
                                ),
                                if (kanji.mnemonicVi != null) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppTheme.warmAmber.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      'Mẹo nhớ: ${kanji.mnemonicVi!}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _index > 0
                        ? () {
                            setState(() => _index--);
                            _speakCurrent();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Trước'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _index + 1 < _total
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primaryIndigo,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () {
                              setState(() => _index++);
                              _speakCurrent();
                            },
                            icon: const Icon(Icons.chevron_right_rounded),
                            label: const Text(
                              'Từ tiếp theo',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          )
                        : FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.sakuraAccent,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _goToSrsSession,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'Bắt đầu ôn SRS ngay',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
