import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/grammar_item.dart';
import '../../data/models/kanji_item.dart';
import '../../data/models/vocab_item.dart';
import '../providers/app_providers.dart';

class _MockQuestion {
  const _MockQuestion({
    required this.section,
    required this.prompt,
    this.subPrompt,
    this.audioText,
    required this.options,
    required this.answer,
  });

  final String section;
  final String prompt;
  final String? subPrompt;
  final String? audioText;
  final List<String> options;
  final String answer;
}

class JlptMiniTestScreen extends ConsumerStatefulWidget {
  const JlptMiniTestScreen({
    super.key,
    required this.vocabularies,
    required this.kanjis,
    required this.grammars,
    this.jlptLevel = 'N5',
  });

  final List<VocabItem> vocabularies;
  final List<KanjiItem> kanjis;
  final List<GrammarItem> grammars;
  final String jlptLevel;

  @override
  ConsumerState<JlptMiniTestScreen> createState() => _JlptMiniTestScreenState();
}

class _JlptMiniTestScreenState extends ConsumerState<JlptMiniTestScreen> {
  final _random = Random();
  late List<_MockQuestion> _questions;
  int _index = 0;
  final Map<int, String> _answers = {};
  int _secondsLeft = 300;
  bool _finished = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initExam();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _initExam() {
    _timer?.cancel();
    final qs = <_MockQuestion>[];

    final vocabs = [...widget.vocabularies]..shuffle(_random);
    for (final v in vocabs.take(3)) {
      final distractors = widget.vocabularies
          .where((x) => x.id != v.id)
          .map((x) => x.meaningVi)
          .toSet()
          .toList()
        ..shuffle(_random);
      final opts = [v.meaningVi, ...distractors.take(3)]..shuffle(_random);
      qs.add(
        _MockQuestion(
          section: 'Từ vựng',
          prompt: v.word,
          subPrompt: v.reading,
          audioText: v.reading,
          options: opts,
          answer: v.meaningVi,
        ),
      );
    }

    final kanjis = [...widget.kanjis]..shuffle(_random);
    for (final k in kanjis.take(3)) {
      final ans = '${k.hanViet} — ${k.meaningVi}';
      final distractors = widget.kanjis
          .where((x) => x.id != k.id)
          .map((x) => '${x.hanViet} — ${x.meaningVi}')
          .toSet()
          .toList()
        ..shuffle(_random);
      final opts = [ans, ...distractors.take(3)]..shuffle(_random);
      qs.add(
        _MockQuestion(
          section: 'Kanji',
          prompt: k.character,
          subPrompt: '${k.strokeCount} nét • ${k.topic ?? widget.jlptLevel}',
          options: opts,
          answer: ans,
        ),
      );
    }

    final grammars = [...widget.grammars]..shuffle(_random);
    for (final g in grammars.take(3)) {
      final distractors = widget.grammars
          .where((x) => x.id != g.id)
          .map((x) => x.titleVi)
          .toSet()
          .toList()
        ..shuffle(_random);
      final opts = [g.titleVi, ...distractors.take(3)]..shuffle(_random);
      qs.add(
        _MockQuestion(
          section: 'Ngữ pháp',
          prompt: g.pattern,
          subPrompt: g.examples.isNotEmpty ? g.examples.first.ja : null,
          audioText: g.examples.isNotEmpty ? g.examples.first.ja : null,
          options: opts,
          answer: g.titleVi,
        ),
      );
    }

    final listenPool = [...widget.vocabularies]..shuffle(_random);
    for (final v in listenPool.take(3)) {
      final distractors = widget.vocabularies
          .where((x) => x.id != v.id)
          .map((x) => x.meaningVi)
          .toSet()
          .toList()
        ..shuffle(_random);
      final opts = [v.meaningVi, ...distractors.take(3)]..shuffle(_random);
      qs.add(
        _MockQuestion(
          section: 'Nghe hiểu',
          prompt: 'Nghe âm thanh và chọn nghĩa đúng',
          audioText: v.reading,
          options: opts,
          answer: v.meaningVi,
        ),
      );
    }

    _questions = qs;
    _index = 0;
    _answers.clear();
    _secondsLeft = 300;
    _finished = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finished) return;
      if (_secondsLeft <= 1) {
        _completeExam();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _completeExam() {
    _timer?.cancel();
    var correct = 0;
    for (var i = 0; i < _questions.length; i++) {
      if (_answers[i] == _questions[i].answer) correct++;
    }
    final xp = 20 + correct * 5;
    HapticFeedback.mediumImpact();
    ref.read(appSettingsProvider.notifier).addBonusXp(xp);
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    if (_finished || _questions.isEmpty) {
      final sections = <String, ({int correct, int total})>{
        'Từ vựng': (correct: 0, total: 0),
        'Kanji': (correct: 0, total: 0),
        'Ngữ pháp': (correct: 0, total: 0),
        'Nghe hiểu': (correct: 0, total: 0),
      };
      var totalScore = 0;
      for (var i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        final prev = sections[q.section]!;
        final ok = _answers[i] == q.answer;
        if (ok) totalScore++;
        sections[q.section] = (
          correct: prev.correct + (ok ? 1 : 0),
          total: prev.total + 1,
        );
      }

      return Scaffold(
        appBar: AppBar(title: Text('Kết quả Thi thử JLPT ${widget.jlptLevel}')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: PremiumSurfaceCard(
                radius: 26,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HankoStamp(
                      text: totalScore >= 8 ? '合格' : '努力',
                      size: 66,
                      color: totalScore >= 8
                          ? AppTheme.matchaGreen
                          : AppTheme.sakuraAccent,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Điểm số: $totalScore / ${_questions.length}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  const SizedBox(height: 8),
                  SoftBadge(
                    label: '+${20 + totalScore * 5} XP thưởng',
                    color: AppTheme.warmAmber,
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.1,
                    children: sections.entries.map((entry) {
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryIndigo.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${entry.value.correct} / ${entry.value.total}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.sakuraAccent,
                      ),
                      onPressed: () => setState(_initExam),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Làm đề thi mới'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      );
    }

    final q = _questions[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Thi thử Mini JLPT ${widget.jlptLevel}'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SoftBadge(
                label: '⏱ $mins:$secs',
                color: AppTheme.primaryIndigo,
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: SoftBadge(
                label: '${_index + 1}/${_questions.length}',
                color: AppTheme.sakuraAccent,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SoftBadge(
                label: 'Phần: ${q.section}',
                color: AppTheme.matchaGreen,
              ),
            ),
            const SizedBox(height: 12),
            PremiumSurfaceCard(
              radius: 24,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Text(
                      q.prompt,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: q.prompt.length <= 2 ? 44 : 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (q.subPrompt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        q.subPrompt!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    if (q.audioText != null) ...[
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            ref.read(ttsServiceProvider).speak(q.audioText!),
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: const Text('Nghe phát âm'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                children: q.options.map((opt) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        _answers[_index] = opt;
                        if (_index + 1 < _questions.length) {
                          setState(() => _index++);
                        } else {
                          _completeExam();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 15,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.cardBorderLight),
                        ),
                        child: Text(
                          opt,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
