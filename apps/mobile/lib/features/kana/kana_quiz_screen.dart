import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kana_item.dart';
import '../providers/app_providers.dart';

class KanaQuizScreen extends ConsumerStatefulWidget {
  const KanaQuizScreen({super.key, required this.items, required this.title});

  final List<KanaItem> items;
  final String title;

  @override
  ConsumerState<KanaQuizScreen> createState() => _KanaQuizScreenState();
}

class _KanaQuizScreenState extends ConsumerState<KanaQuizScreen> {
  final _random = Random();
  late List<KanaItem> _questions;
  int _currentIndex = 0;
  int _score = 0;
  String? _selectedRomaji;
  late List<String> _options;

  @override
  void initState() {
    super.initState();
    _initQuiz();
  }

  void _initQuiz() {
    final pool = [...widget.items]..shuffle(_random);
    _questions = pool.take(min(10, pool.length)).toList();
    _currentIndex = 0;
    _score = 0;
    _selectedRomaji = null;
    _buildOptions();
  }

  void _buildOptions() {
    if (_currentIndex >= _questions.length) return;
    final target = _questions[_currentIndex];
    final distractors = widget.items
        .where((e) => e.romaji != target.romaji)
        .map((e) => e.romaji)
        .toSet()
        .toList()
      ..shuffle(_random);
    _options = [target.romaji, ...distractors.take(3)]..shuffle(_random);
  }

  void _choose(String romaji) {
    if (_selectedRomaji != null) return;
    final correct = _questions[_currentIndex].romaji == romaji;
    setState(() {
      _selectedRomaji = romaji;
      if (correct) _score++;
    });
    ref.read(ttsServiceProvider).speak(_questions[_currentIndex].char);
  }

  void _next() {
    setState(() {
      _currentIndex++;
      _selectedRomaji = null;
      _buildOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_currentIndex >= _questions.length) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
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
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.warmAmber.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.emoji_events_rounded, size: 58, color: AppTheme.warmAmber),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Hoàn thành bài kiểm tra!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Điểm của bạn: $_score / ${_questions.length}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppTheme.sakuraAccent),
                      onPressed: () => setState(_initQuiz),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Làm lại lượt mới'),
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

    final current = _questions[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: SoftBadge(
                label: '${_currentIndex + 1}/${_questions.length}',
                color: AppTheme.primaryIndigo,
              ),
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
                value: (_currentIndex + 1) / _questions.length,
                minHeight: 7,
                backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.sakuraAccent),
              ),
            ),
            const SizedBox(height: 24),
            PremiumSurfaceCard(
              radius: 26,
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Text(
                      current.char,
                      style: const TextStyle(fontSize: 92, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => ref.read(ttsServiceProvider).speak(current.char),
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('Nghe phát âm'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.1,
              children: _options.map((opt) {
                final isSelected = _selectedRomaji == opt;
                final isCorrect = opt == current.romaji;
                Color? borderColor;
                Color? fillColor;
                if (_selectedRomaji != null) {
                  if (isCorrect) {
                    borderColor = AppTheme.matchaGreen;
                    fillColor = AppTheme.matchaGreen.withValues(alpha: 0.12);
                  } else if (isSelected) {
                    borderColor = AppTheme.sakuraAccent;
                    fillColor = AppTheme.sakuraAccent.withValues(alpha: 0.12);
                  }
                }
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _choose(opt),
                  child: Container(
                    decoration: BoxDecoration(
                      color: fillColor ?? Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: borderColor ?? AppTheme.cardBorderLight,
                        width: borderColor != null ? 2 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      opt,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                );
              }).toList(),
            ),
            const Spacer(),
            if (_selectedRomaji != null)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_currentIndex + 1 == _questions.length ? 'Xem kết quả' : 'Câu tiếp theo'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
