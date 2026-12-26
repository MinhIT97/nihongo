import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/grammar_item.dart';
import '../providers/app_providers.dart';

class _SentenceQuestion {
  const _SentenceQuestion({
    required this.grammar,
    required this.example,
    required this.pool,
  });

  final GrammarItem grammar;
  final GrammarExample example;
  final List<_PoolChunk> pool;
}

class _PoolChunk {
  const _PoolChunk({required this.id, required this.text});

  final int id;
  final String text;
}

class SentenceBuilderScreen extends ConsumerStatefulWidget {
  const SentenceBuilderScreen({
    super.key,
    required this.grammars,
    this.topicLabel = 'Tất cả ngữ pháp',
    this.jlptLevel = 'N5',
  });

  final List<GrammarItem> grammars;
  final String topicLabel;
  final String jlptLevel;

  @override
  ConsumerState<SentenceBuilderScreen> createState() =>
      _SentenceBuilderScreenState();
}

class _SentenceBuilderScreenState extends ConsumerState<SentenceBuilderScreen> {
  final _random = Random();
  late List<_SentenceQuestion> _questions;
  int _index = 0;
  final List<int> _selectedIds = [];
  String _status = 'idle'; // idle | correct | wrong
  int _score = 0;
  int _combo = 0;
  int _earnedXp = 0;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  void _initSession() {
    final all = <_SentenceQuestion>[];
    for (final grammar in widget.grammars) {
      for (final ex in grammar.examples) {
        final chunks = ex.resolvedChunks();
        final indexed = [
          for (var i = 0; i < chunks.length; i++)
            _PoolChunk(id: i, text: chunks[i]),
        ]..shuffle(_random);
        all.add(_SentenceQuestion(grammar: grammar, example: ex, pool: indexed));
      }
    }
    all.shuffle(_random);
    _questions = all.take(min(8, all.length)).toList();
    _index = 0;
    _selectedIds.clear();
    _status = 'idle';
    _score = 0;
    _combo = 0;
    _earnedXp = 0;
    _showHint = false;
  }

  void _checkAnswer() {
    if (_status != 'idle' || _index >= _questions.length) return;
    final q = _questions[_index];
    final built = _selectedIds
        .map((id) => q.pool.firstWhere((p) => p.id == id).text)
        .join();
    final isCorrect = built == q.example.ja;

    setState(() {
      _status = isCorrect ? 'correct' : 'wrong';
      if (isCorrect) {
        _score++;
        _combo++;
        final gain = 15 + min<int>(10, _combo * 2);
        _earnedXp += gain;
        HapticFeedback.lightImpact();
        ref.read(appSettingsProvider.notifier).addBonusXp(gain);
      } else {
        _combo = 0;
        HapticFeedback.vibrate();
      }
    });
    ref.read(ttsServiceProvider).speak(q.example.ja, rate: 0.55);
  }

  void _nextQuestion() {
    setState(() {
      _index++;
      _selectedIds.clear();
      _status = 'idle';
      _showHint = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _questions.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ghép câu Ngữ pháp')),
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
                    HankoStamp(
                      text: '達成\n${widget.jlptLevel}',
                      size: 68,
                      color: AppTheme.matchaGreen,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Đúng $_score / ${_questions.length} câu',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  const SizedBox(height: 10),
                  SoftBadge(
                    label: '+$_earnedXp XP tích lũy',
                    color: AppTheme.warmAmber,
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.matchaGreen,
                      ),
                      onPressed: () => setState(_initSession),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Luyện bộ câu mới'),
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
    final selectedChunks = _selectedIds
        .map((id) => q.pool.firstWhere((p) => p.id == id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ghép câu Ngữ pháp'),
        actions: [
          if (_combo >= 2)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SoftBadge(
                  label: '🔥 x$_combo',
                  color: AppTheme.sakuraAccent,
                ),
              ),
            ),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SoftBadge(
                label: '+$_earnedXp XP',
                color: AppTheme.warmAmber,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: SoftBadge(
                label: '${_index + 1}/${_questions.length}',
                color: AppTheme.primaryIndigo,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (_index + 1) / _questions.length,
                minHeight: 7,
                backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.matchaGreen,
                ),
              ),
            ),
            const SizedBox(height: 14),
            PremiumSurfaceCard(
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.topicLabel.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.matchaGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    q.example.vi,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.lightbulb_outline, size: 16),
                        label: Text(
                          _showHint ? q.grammar.pattern : 'Gợi ý mẫu câu',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => setState(() => _showHint = !_showHint),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.volume_up_rounded, size: 16),
                        label: const Text(
                          'Nghe mẫu',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: () => ref
                            .read(ttsServiceProvider)
                            .speak(q.example.ja, rate: 0.52),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(minHeight: 84),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _status == 'correct'
                    ? AppTheme.matchaGreen.withValues(alpha: 0.1)
                    : (_status == 'wrong'
                          ? AppTheme.sakuraAccent.withValues(alpha: 0.1)
                          : Theme.of(context).cardTheme.color),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _status == 'correct'
                      ? AppTheme.matchaGreen
                      : (_status == 'wrong'
                            ? AppTheme.sakuraAccent
                            : AppTheme.cardBorderLight),
                  width: 1.5,
                ),
              ),
              child: selectedChunks.isEmpty
                  ? Center(
                      child: Text(
                        'Chạm các mảnh từ bên dưới để ghép thành câu đúng...',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: selectedChunks
                          .map((chunk) {
                            final isDark =
                                Theme.of(context).brightness == Brightness.dark;
                            final chipBg = _status == 'correct'
                                ? AppTheme.matchaGreen.withValues(
                                    alpha: isDark ? 0.25 : 0.14,
                                  )
                                : _status == 'wrong'
                                ? AppTheme.sakuraAccent.withValues(
                                    alpha: isDark ? 0.25 : 0.14,
                                  )
                                : (isDark
                                      ? AppTheme.darkSurface
                                      : Colors.white);
                            final chipBorder = _status == 'correct'
                                ? AppTheme.matchaGreen
                                : _status == 'wrong'
                                ? AppTheme.sakuraAccent
                                : (isDark
                                      ? AppTheme.darkBorder
                                      : AppTheme.cardBorderLight);
                            final chipText = _status == 'correct'
                                ? (isDark
                                      ? const Color(0xFF7BE8B7)
                                      : AppTheme.matchaGreen)
                                : _status == 'wrong'
                                ? (isDark
                                      ? const Color(0xFFFF9E96)
                                      : AppTheme.sakuraAccent)
                                : (isDark
                                      ? Colors.white
                                      : AppTheme.primaryIndigo);

                            return Material(
                              color: chipBg,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: _status == 'idle'
                                    ? () => setState(
                                        () => _selectedIds.remove(chunk.id),
                                      )
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: chipBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    chunk.text,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: chipText,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          })
                          .toList(),
                    ),
            ),
            if (_status != 'idle') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (_status == 'correct'
                          ? AppTheme.matchaGreen
                          : AppTheme.sakuraAccent)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _status == 'correct'
                          ? 'Chính xác!'
                          : 'Đáp án đúng: ${q.example.ja}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _status == 'correct'
                            ? AppTheme.matchaGreen
                            : AppTheme.sakuraAccent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      q.example.furigana,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Expanded(
              child: _status == 'idle'
                  ? SingleChildScrollView(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 10,
                        children: q.pool.map((chunk) {
                          final used = _selectedIds.contains(chunk.id);
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          if (used) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : AppTheme.primaryIndigo.withValues(
                                        alpha: 0.06,
                                      ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark
                                      ? AppTheme.darkBorder
                                      : AppTheme.cardBorderLight,
                                ),
                              ),
                              child: Text(
                                chunk.text,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: Colors.transparent,
                                ),
                              ),
                            );
                          }
                          return Material(
                            color: isDark
                                ? AppTheme.darkSurface
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => _selectedIds.add(chunk.id)),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isDark
                                        ? AppTheme.darkBorder
                                        : AppTheme.cardBorderLight,
                                    width: 1.2,
                                  ),
                                ),
                                child: Text(
                                  chunk.text,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: isDark
                                        ? Colors.white
                                        : AppTheme.primaryIndigo,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Row(
              children: [
                if (_status == 'idle') ...[
                  OutlinedButton(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => setState(_selectedIds.clear),
                    child: const Text('Xóa hết'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.matchaGreen,
                      ),
                      onPressed: _selectedIds.isEmpty ? null : _checkAnswer,
                      child: const Text('Kiểm tra đáp án'),
                    ),
                  ),
                ] else
                  Expanded(
                    child: FilledButton(
                      onPressed: _nextQuestion,
                      child: Text(
                        _index + 1 == _questions.length
                            ? 'Xem tổng kết'
                            : 'Câu tiếp theo',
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
