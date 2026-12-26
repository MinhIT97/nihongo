import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/srs/fsrs_scheduler.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/local/app_database.dart';
import '../providers/app_providers.dart';

class FlashcardSessionScreen extends ConsumerStatefulWidget {
  const FlashcardSessionScreen({
    super.key,
    required this.title,
    required this.queue,
  });

  final String title;
  final List<StudyQueueItem> queue;

  @override
  ConsumerState<FlashcardSessionScreen> createState() => _FlashcardSessionScreenState();
}

class _FlashcardSessionScreenState extends ConsumerState<FlashcardSessionScreen>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  bool _revealed = false;
  int _correctCount = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _sessionXp = 0;
  DateTime _cardShownAt = DateTime.now();
  bool _saving = false;
  bool _slowSpeech = true;

  late final AnimationController _flipCtrl;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  StudyQueueItem get _current => widget.queue[_index];

  void _reveal() {
    if (_revealed) return;
    setState(() => _revealed = true);
    _flipCtrl.forward();
    _speakCurrent();
  }

  Future<void> _rate(SrsRating rating) async {
    if (_saving) return;
    setState(() => _saving = true);

    final seconds = DateTime.now().difference(_cardShownAt).inSeconds.clamp(2, 120);
    await ref.read(appDatabaseProvider).recordReview(
          itemType: _current.itemType,
          itemId: _current.itemId,
          currentState: _current.scheduleState,
          rating: rating,
          studySeconds: seconds,
        );
    ref.invalidate(dashboardSummaryProvider);

    if (rating != SrsRating.again) {
      _correctCount++;
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      _sessionXp += 12;
      HapticFeedback.lightImpact();
    } else {
      _combo = 0;
      _sessionXp += 5;
      HapticFeedback.vibrate();
    }

    if (!mounted) return;
    _flipCtrl.reset();
    setState(() {
      _index++;
      _revealed = false;
      _saving = false;
      _cardShownAt = DateTime.now();
    });
  }

  void _speakCurrent() {
    final tts = ref.read(ttsServiceProvider);
    final rate = _slowSpeech ? 0.42 : 0.68;
    if (_current.vocab != null) {
      tts.speak(_current.vocab!.reading, rate: rate);
    } else if (_current.kanji != null) {
      final ex = _current.kanji!.examples;
      tts.speak(ex.isNotEmpty ? ex.first.word : _current.kanji!.character, rate: rate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (widget.queue.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(
          child: PremiumSurfaceCard(
            padding: const EdgeInsets.all(28),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.done_all_rounded, size: 54, color: AppTheme.matchaGreen),
                SizedBox(height: 12),
                Text('Hiện tại không có thẻ nào cần ôn!', style: TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
    }

    if (_index >= widget.queue.length) {
      final settings = ref.watch(appSettingsProvider);
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: PremiumSurfaceCard(
                padding: const EdgeInsets.all(28),
                radius: 28,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HankoStamp(
                      text: '完了\nGOOD',
                      size: 68,
                      color: AppTheme.matchaGreen,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Hoàn thành phiên ôn tập!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Đã học ${widget.queue.length} thẻ • Ghi nhớ tốt $_correctCount/${widget.queue.length}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      SoftBadge(
                        label: '+$_sessionXp XP',
                        color: AppTheme.warmAmber,
                      ),
                      if (_bestCombo >= 2)
                        SoftBadge(
                          label: 'Combo tối đa x$_bestCombo',
                          color: AppTheme.sakuraAccent,
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (settings.isLoggedIn) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: AppTheme.sakuraAccent),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            final msg = await ref.read(appSettingsProvider.notifier).syncNow();
                            messenger.showSnackBar(SnackBar(content: Text(msg)));
                          } catch (e) {
                            messenger.showSnackBar(SnackBar(content: Text('$e')));
                          }
                        },
                        icon: const Icon(Icons.cloud_upload_rounded),
                        label: const Text('Đồng bộ tiến độ'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Quay lại'),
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

    final settings = ref.watch(appSettingsProvider);
    final scheduler = ref.read(fsrsSchedulerProvider);
    final remaining = widget.queue.length - _index - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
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
                label: '+$_sessionXp XP',
                color: AppTheme.warmAmber,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: SoftBadge(
                label: '${_index + 1} / ${widget.queue.length}',
                color: AppTheme.primaryIndigo,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (_index + 1) / widget.queue.length,
                  minHeight: 7,
                  backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.sakuraAccent),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Physical deck stack layers behind active card
                    if (remaining >= 2)
                      Positioned.fill(
                        top: 16,
                        left: 16,
                        right: 16,
                        child: Container(
                          decoration: BoxDecoration(
                            color: (isDark ? AppTheme.darkSurface : Colors.white).withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight,
                            ),
                          ),
                        ),
                      ),
                    if (remaining >= 1)
                      Positioned.fill(
                        top: 8,
                        left: 8,
                        right: 8,
                        child: Container(
                          decoration: BoxDecoration(
                            color: (isDark ? AppTheme.darkSurface : Colors.white).withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight,
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      bottom: remaining >= 1 ? 10 : 0,
                      child: GestureDetector(
                        onTap: _reveal,
                        child: AnimatedBuilder(
                          animation: _flipCtrl,
                          builder: (context, _) {
                            final angle = _flipCtrl.value * math.pi;
                            final showBack = angle >= (math.pi / 2);

                            return Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.001)
                                ..rotateY(angle),
                              child: showBack
                                  ? Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.identity()..rotateY(math.pi),
                                      child: _buildCardSurface(
                                        child: _buildBackSide(context, settings),
                                      ),
                                    )
                                  : _buildCardSurface(
                                      child: _buildFrontSide(context, settings),
                                    ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (!_revealed)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _reveal,
                    icon: const Icon(Icons.flip_rounded),
                    label: const Text('Lật thẻ xem đáp án'),
                  ),
                )
              else
                Row(
                  children: SrsRating.values.map((rating) {
                    final interval = scheduler.previewIntervalLabel(_current.scheduleState, rating);
                    final color = switch (rating) {
                      SrsRating.again => AppTheme.sakuraAccent,
                      SrsRating.hard => AppTheme.warmAmber,
                      SrsRating.good => AppTheme.matchaGreen,
                      SrsRating.easy => AppTheme.primaryIndigo,
                    };

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: PressableScale(
                          onTap: _saving ? null : () => _rate(rating),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: color.withValues(alpha: 0.35)),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  rating.label,
                                  style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  interval,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardSurface({required Widget child}) {
    return PremiumSurfaceCard(
      radius: 28,
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Center(
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Widget _buildAudioControls() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: _speakCurrent,
          icon: const Icon(Icons.volume_up_rounded),
        ),
        const SizedBox(width: 8),
        ActionChip(
          avatar: const Icon(Icons.speed_rounded, size: 16),
          label: Text(_slowSpeech ? 'Chậm' : 'Tự nhiên'),
          onPressed: () {
            setState(() => _slowSpeech = !_slowSpeech);
            _speakCurrent();
          },
        ),
      ],
    );
  }

  Widget _buildFrontSide(BuildContext context, AppSettingsState settings) {
    if (_current.vocab != null) {
      final v = _current.vocab!;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SoftBadge(label: '${v.jlptLevel} • ${v.topic}', color: AppTheme.primaryIndigo),
          const SizedBox(height: 26),
          Text(
            v.word,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800),
          ),
          if (settings.showFurigana && v.reading != v.word) ...[
            const SizedBox(height: 10),
            Text(
              v.reading,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.sakuraAccent,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
          if (settings.showRomaji) ...[
            const SizedBox(height: 6),
            Text(
              v.romaji,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.mutedTextLight),
            ),
          ],
          const SizedBox(height: 20),
          _buildAudioControls(),
          const SizedBox(height: 26),
          Text(
            'Chạm vào thẻ để lật đáp án',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.mutedTextLight),
          ),
        ],
      );
    }

    final k = _current.kanji!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SoftBadge(label: 'Kanji ${k.jlptLevel} • ${k.strokeCount} nét', color: AppTheme.sakuraAccent),
        const SizedBox(height: 28),
        Text(
          k.character,
          style: const TextStyle(fontSize: 84, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        _buildAudioControls(),
        const SizedBox(height: 26),
        Text(
          'Chạm vào thẻ để xem âm Hán-Việt & nghĩa',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.mutedTextLight),
        ),
      ],
    );
  }

  Widget _buildBackSide(BuildContext context, AppSettingsState settings) {
    if (_current.vocab != null) {
      final v = _current.vocab!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  v.word,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                ),
                if (v.reading != v.word)
                  Text(v.reading, style: const TextStyle(fontSize: 16, color: AppTheme.mutedTextLight)),
                const SizedBox(height: 12),
                Text(
                  v.meaningVi,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.sakuraAccent,
                      ),
                ),
                const SizedBox(height: 6),
                SoftBadge(label: v.partOfSpeech, color: AppTheme.primaryIndigo),
              ],
            ),
          ),
          if (v.exampleJa != null) ...[
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryIndigo.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: const Border(
                  left: BorderSide(color: AppTheme.sakuraAccent, width: 4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          v.exampleJa!,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref.read(ttsServiceProvider).speak(
                              v.exampleJa!,
                              rate: _slowSpeech ? 0.42 : 0.68,
                            ),
                        icon: const Icon(Icons.volume_up_rounded, size: 20),
                      ),
                    ],
                  ),
                  if (settings.showFurigana && v.exampleFurigana != null)
                    Text(v.exampleFurigana!, style: Theme.of(context).textTheme.bodySmall),
                  if (v.exampleVi != null) ...[
                    const SizedBox(height: 4),
                    Text(v.exampleVi!, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    }

    final k = _current.kanji!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Column(
            children: [
              Text(k.character, style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                '${k.hanViet} — ${k.meaningVi}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.sakuraAccent,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (k.onYomi.isNotEmpty) Text('• Âm On: ${k.onYomi.join('、 ')}'),
        if (k.kunYomi.isNotEmpty) Text('• Âm Kun: ${k.kunYomi.join('、 ')}'),
        if (k.mnemonicVi != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.warmAmber.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text('Mẹo nhớ: ${k.mnemonicVi!}'),
          ),
        ],
        if (k.examples.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Từ ghép ví dụ:', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          ...k.examples.map((e) => Text('• ${e.word} (${e.reading}): ${e.meaningVi}')),
        ],
      ],
    );
  }
}
