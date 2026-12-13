import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/vocab_item.dart';
import '../providers/app_providers.dart';

class VocabQuizScreen extends ConsumerStatefulWidget {
  const VocabQuizScreen({super.key, required this.items});

  final List<VocabItem> items;

  @override
  ConsumerState<VocabQuizScreen> createState() => _VocabQuizScreenState();
}

class _VocabQuizScreenState extends ConsumerState<VocabQuizScreen> {
  final _random = Random();
  late List<VocabItem> _questions;
  int _index = 0;
  int _score = 0;
  String? _selectedMeaning;
  late List<String> _options;

  @override
  void initState() {
    super.initState();
    _initQuiz();
  }

  void _initQuiz() {
    final pool = [...widget.items]..shuffle(_random);
    _questions = pool.take(min(10, pool.length)).toList();
    _index = 0;
    _score = 0;
    _selectedMeaning = null;
    _buildOptions();
  }

  void _buildOptions() {
    if (_index >= _questions.length) return;
    final target = _questions[_index];
    final distractors = widget.items
        .where((e) => e.id != target.id)
        .map((e) => e.meaningVi)
        .toSet()
        .toList()
      ..shuffle(_random);
    _options = [target.meaningVi, ...distractors.take(3)]..shuffle(_random);
  }

  void _pick(String meaning) {
    if (_selectedMeaning != null) return;
    setState(() {
      _selectedMeaning = meaning;
      if (meaning == _questions[_index].meaningVi) _score++;
    });
    ref.read(ttsServiceProvider).speak(_questions[_index].reading);
  }

  void _next() {
    setState(() {
      _index++;
      _selectedMeaning = null;
      _buildOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _questions.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trắc nghiệm Từ vựng N5')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: PremiumSurfaceCard(
              padding: const EdgeInsets.all(28),
              radius: 26,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.warmAmber.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.workspace_premium_rounded, size: 58, color: AppTheme.warmAmber),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kết quả: $_score / ${_questions.length}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppTheme.sakuraAccent),
                      onPressed: () => setState(_initQuiz),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Thi lượt mới'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final q = _questions[_index];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trắc nghiệm N5'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: SoftBadge(label: '${_index + 1}/${_questions.length}', color: AppTheme.primaryIndigo),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (_index + 1) / _questions.length,
                minHeight: 7,
                backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.sakuraAccent),
              ),
            ),
            const SizedBox(height: 22),
            PremiumSurfaceCard(
              radius: 26,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Text(
                      q.word,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(q.reading, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    IconButton.filledTonal(
                      onPressed: () => ref.read(ttsServiceProvider).speak(q.reading),
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ..._options.map((opt) {
              final isSelected = _selectedMeaning == opt;
              final isCorrect = opt == q.meaningVi;
              Color? borderColor;
              Color? fillColor;
              if (_selectedMeaning != null) {
                if (isCorrect) {
                  borderColor = AppTheme.matchaGreen;
                  fillColor = AppTheme.matchaGreen.withValues(alpha: 0.12);
                } else if (isSelected) {
                  borderColor = AppTheme.sakuraAccent;
                  fillColor = AppTheme.sakuraAccent.withValues(alpha: 0.12);
                }
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _pick(opt),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    decoration: BoxDecoration(
                      color: fillColor ?? Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: borderColor ?? AppTheme.cardBorderLight,
                        width: borderColor != null ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      opt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              );
            }),
            const Spacer(),
            if (_selectedMeaning != null)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_index + 1 == _questions.length ? 'Hoàn tất' : 'Câu tiếp theo'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
