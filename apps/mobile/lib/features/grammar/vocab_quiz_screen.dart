import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/vocab_item.dart';
import '../providers/app_providers.dart';

class VocabQuizScreen extends ConsumerStatefulWidget {
  const VocabQuizScreen({
    super.key,
    required this.items,
    this.listeningOnly = false,
  });

  final List<VocabItem> items;
  final bool listeningOnly;

  @override
  ConsumerState<VocabQuizScreen> createState() => _VocabQuizScreenState();
}

class _VocabQuizScreenState extends ConsumerState<VocabQuizScreen> {
  final _random = Random();
  late List<VocabItem> _questions;
  int _index = 0;
  int _score = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _earnedXp = 0;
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
    _combo = 0;
    _bestCombo = 0;
    _earnedXp = 0;
    _selectedMeaning = null;
    _buildOptions();
    if (widget.listeningOnly && _questions.isNotEmpty) {
      Future.microtask(() {
        if (mounted) {
          ref.read(ttsServiceProvider).speak(_questions.first.reading, rate: 0.55);
        }
      });
    }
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
    final q = _questions[_index];
    final isCorrect = meaning == q.meaningVi;
    setState(() {
      _selectedMeaning = meaning;
      if (isCorrect) {
        _score++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
        final gain = 10 + min<int>(10, _combo * 2);
        _earnedXp += gain;
        HapticFeedback.lightImpact();
        ref.read(appSettingsProvider.notifier).addBonusXp(gain);
      } else {
        _combo = 0;
        HapticFeedback.vibrate();
      }
    });
    ref.read(ttsServiceProvider).speak(q.reading);
  }

  void _next() {
    setState(() {
      _index++;
      _selectedMeaning = null;
      _buildOptions();
    });
    if (widget.listeningOnly && _index < _questions.length) {
      ref.read(ttsServiceProvider).speak(_questions[_index].reading, rate: 0.55);
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = ref.watch(appSettingsProvider.select((s) => s.preferredLevel));
    final screenTitle = widget.listeningOnly
        ? 'Nghe & Chọn Từ vựng'
        : 'Trắc nghiệm Từ vựng $level';

    if (_index >= _questions.length) {
      return Scaffold(
        appBar: AppBar(title: Text(screenTitle)),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: PremiumSurfaceCard(
                padding: const EdgeInsets.all(28),
                radius: 26,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HankoStamp(
                      text: '満点\nGOOD',
                      size: 68,
                      color: AppTheme.matchaGreen,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Kết quả: $_score / ${_questions.length}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      SoftBadge(label: '+$_earnedXp XP', color: AppTheme.warmAmber),
                      if (_bestCombo >= 2)
                        SoftBadge(
                          label: 'Combo tối đa x$_bestCombo',
                          color: AppTheme.sakuraAccent,
                        ),
                    ],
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
        ),
      );
    }

    final q = _questions[_index];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.listeningOnly ? 'Nghe & Chọn' : 'Trắc nghiệm $level'),
        actions: [
          if (_combo >= 2)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SoftBadge(label: '🔥 x$_combo', color: AppTheme.sakuraAccent),
              ),
            ),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SoftBadge(label: '+$_earnedXp XP', color: AppTheme.warmAmber),
            ),
          ),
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
            const SizedBox(height: 20),
            PremiumSurfaceCard(
              radius: 26,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
              child: SizedBox(
                width: double.infinity,
                child: widget.listeningOnly && _selectedMeaning == null
                    ? Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.headphones_rounded,
                              size: 34,
                              color: AppTheme.primaryIndigo,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Bấm nghe và chọn nghĩa đúng bên dưới',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FilledButton.icon(
                                onPressed: () => ref.read(ttsServiceProvider).speak(q.reading, rate: 0.62),
                                icon: const Icon(Icons.volume_up_rounded, size: 18),
                                label: const Text('Nghe chuẩn'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed: () => ref.read(ttsServiceProvider).speak(q.reading, rate: 0.38),
                                child: const Text('Chậm'),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Column(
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
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                children: _options.map((opt) {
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
                        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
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
                }).toList(),
              ),
            ),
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
