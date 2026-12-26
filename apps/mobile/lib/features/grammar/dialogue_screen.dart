import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/jlpt_level_picker.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/dialogue_item.dart';
import '../providers/app_providers.dart';

class DialogueScreen extends ConsumerStatefulWidget {
  const DialogueScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<DialogueScreen> createState() => _DialogueScreenState();
}

class _DialogueScreenState extends ConsumerState<DialogueScreen> {
  late int _selectedIdx;
  bool _showFurigana = true;
  bool _showVi = true;
  bool _slowMode = false;
  int? _activeLine;
  int _playbackGen = 0;
  final Set<String> _completedIds = {};
  late final Future<List<DialogueItem>> _dialoguesFuture;

  @override
  void initState() {
    super.initState();
    _selectedIdx = widget.initialIndex;
    _dialoguesFuture = ref.read(appDatabaseProvider).getDialogues();
  }

  @override
  void dispose() {
    _playbackGen++;
    ref.read(ttsServiceProvider).stop();
    super.dispose();
  }

  Future<void> _playAll(DialogueItem dialogue) async {
    final gen = ++_playbackGen;
    final tts = ref.read(ttsServiceProvider);
    for (var i = 0; i < dialogue.lines.length; i++) {
      if (!mounted || gen != _playbackGen) return;
      setState(() => _activeLine = i);
      final line = dialogue.lines[i];
      await tts.speak(line.ja, rate: _slowMode ? 0.36 : 0.52);
      final baseMs = (line.ja.length * 145).clamp(1900, 4600);
      final delayMs = _slowMode ? (baseMs * 1.35).round() : baseMs;
      await Future<void>.delayed(Duration(milliseconds: delayMs));
    }
    if (mounted && gen == _playbackGen) {
      setState(() => _activeLine = null);
    }
  }

  void _stopPlayback() {
    _playbackGen++;
    ref.read(ttsServiceProvider).stop();
    if (mounted) setState(() => _activeLine = null);
  }

  void _playLine(DialogueLine line, int index) {
    _stopPlayback();
    setState(() => _activeLine = index);
    ref.read(ttsServiceProvider).speak(line.ja, rate: _slowMode ? 0.36 : 0.52);
  }

  @override
  Widget build(BuildContext context) {
    final level = ref.watch(appSettingsProvider.select((s) => s.preferredLevel));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hội thoại Kaiwa $level'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: JlptLevelPill(compact: true),
          ),
        ],
      ),
      body: FutureBuilder<List<DialogueItem>>(
        future: _dialoguesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allDialogues = snapshot.data ?? const [];
          final dialogues = allDialogues
              .where((d) => d.jlptLevel.toUpperCase() == level)
              .toList();
          if (dialogues.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: JlptEmptyLevelCard(
                  level: level,
                  sectionTitle: 'hội thoại Kaiwa',
                ),
              ),
            );
          }

          final safeIdx = _selectedIdx.clamp(0, dialogues.length - 1);
          final current = dialogues[safeIdx];
          final done = _completedIds.contains(current.id);
          final isPlaying = _activeLine != null;

          // Assign stable speaker slots so dialogue alternates cleanly left/right.
          final speakerOrder = <String>[];
          for (final line in current.lines) {
            final key = line.speaker.trim().toLowerCase();
            if (!speakerOrder.contains(key)) speakerOrder.add(key);
          }

          return Column(
            children: [
              // Compact, equal-height lesson selector strip
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: dialogues.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final d = dialogues[i];
                    final selected = i == safeIdx;
                    final lessonDone = _completedIds.contains(d.id);
                    return _LessonTabPill(
                      label: 'Bài ${d.lessonNumber}',
                      selected: selected,
                      completed: lessonDone,
                      isDark: isDark,
                      onTap: () {
                        _stopPlayback();
                        setState(() => _selectedIdx = i);
                      },
                    );
                  },
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  children: [
                    // Balanced Lesson Summary & Unified Controls Card
                    PremiumSurfaceCard(
                      radius: 22,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  current.topic.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                    color: AppTheme.matchaGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${current.lines.length} lượt thoại',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white54
                                      : AppTheme.mutedTextLight,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            current.titleVi,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16.5,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            current.contextVi,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: isDark
                                  ? Colors.white60
                                  : AppTheme.mutedTextLight,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.sakuraAccent.withValues(
                                alpha: isDark ? 0.18 : 0.09,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              current.keyPattern,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? const Color(0xFFFFA59D)
                                    : AppTheme.sakuraAccent,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Row 1: Primary Play button + matched Speed toggle
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 44,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: isPlaying
                                          ? AppTheme.primaryIndigo
                                          : AppTheme.sakuraAccent,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: isPlaying
                                        ? _stopPlayback
                                        : () => _playAll(current),
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.stop_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 20,
                                    ),
                                    label: Text(
                                      isPlaying ? 'Dừng phát' : 'Phát cả đoạn',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 44,
                                width: 96,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: _slowMode
                                        ? AppTheme.primaryIndigo.withValues(
                                            alpha: isDark ? 0.25 : 0.08,
                                          )
                                        : (isDark
                                              ? AppTheme.darkBg
                                              : const Color(0xFFFAF8F3)),
                                    foregroundColor: isDark
                                        ? Colors.white
                                        : AppTheme.primaryIndigo,
                                    side: BorderSide(
                                      color: _slowMode
                                          ? AppTheme.primaryIndigo
                                          : (isDark
                                                ? AppTheme.darkBorder
                                                : AppTheme.cardBorderLight),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () =>
                                      setState(() => _slowMode = !_slowMode),
                                  icon: const Icon(
                                    Icons.speed_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    _slowMode ? '0.75x' : '1.0x',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Row 2: Equal-width display toggles
                          Container(
                            height: 38,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppTheme.darkBg
                                  : const Color(0xFFF3EFE6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                _DisplayToggleButton(
                                  label: 'Furigana',
                                  active: _showFurigana,
                                  isDark: isDark,
                                  onTap: () => setState(
                                    () => _showFurigana = !_showFurigana,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                _DisplayToggleButton(
                                  label: 'Nghĩa Việt',
                                  active: _showVi,
                                  isDark: isDark,
                                  onTap: () =>
                                      setState(() => _showVi = !_showVi),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Chat-style Dialogue Bubbles
                    ...List.generate(current.lines.length, (i) {
                      final line = current.lines[i];
                      final isActive = _activeLine == i;
                      final speakerIdx = speakerOrder.indexOf(
                        line.speaker.trim().toLowerCase(),
                      );
                      final isRight = speakerIdx.isOdd;

                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: 12,
                          left: isRight ? 26 : 0,
                          right: isRight ? 0 : 26,
                        ),
                        child: _DialogueBubble(
                          line: line,
                          isRight: isRight,
                          isActive: isActive,
                          showFurigana: _showFurigana,
                          showVi: _showVi,
                          isDark: isDark,
                          onTap: () => _playLine(line, i),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Anchored Bottom Action Bar
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: done
                        ? Container(
                            decoration: BoxDecoration(
                              color: AppTheme.matchaGreen.withValues(
                                alpha: isDark ? 0.22 : 0.13,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppTheme.matchaGreen.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: isDark
                                      ? const Color(0xFF7BE8B7)
                                      : AppTheme.matchaGreen,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Đã hoàn thành • +20 XP',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: isDark
                                        ? const Color(0xFF7BE8B7)
                                        : AppTheme.matchaGreen,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.matchaGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () {
                              setState(() => _completedIds.add(current.id));
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(appSettingsProvider.notifier)
                                  .addBonusXp(20);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Hoàn thành hội thoại! +20 XP',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 20,
                            ),
                            label: const Text(
                              'Hoàn thành (+20 XP)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LessonTabPill extends StatelessWidget {
  const _LessonTabPill({
    required this.label,
    required this.selected,
    required this.completed,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool completed;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? AppTheme.sakuraAccent : AppTheme.primaryIndigo)
        : (isDark ? AppTheme.darkSurface : Colors.white);
    final border = selected
        ? Colors.transparent
        : (isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight);
    final fg = selected
        ? Colors.white
        : (isDark ? Colors.white70 : AppTheme.primaryIndigo);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              if (completed) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? const Color(0xFF7BE8B7)
                        : AppTheme.matchaGreen,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DisplayToggleButton extends StatelessWidget {
  const _DisplayToggleButton({
    required this.label,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? AppTheme.darkSurface : Colors.white;
    final fg = active
        ? (isDark ? Colors.white : AppTheme.primaryIndigo)
        : (isDark ? Colors.white54 : AppTheme.mutedTextLight);

    return Expanded(
      child: Material(
        color: active ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: active
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: AppTheme.primaryIndigo.withValues(
                                alpha: 0.07,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  )
                : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  active
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  size: 14,
                  color: active
                      ? AppTheme.matchaGreen
                      : (isDark ? Colors.white38 : AppTheme.mutedTextLight),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogueBubble extends StatelessWidget {
  const _DialogueBubble({
    required this.line,
    required this.isRight,
    required this.isActive,
    required this.showFurigana,
    required this.showVi,
    required this.isDark,
    required this.onTap,
  });

  final DialogueLine line;
  final bool isRight;
  final bool isActive;
  final bool showFurigana;
  final bool showVi;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = isRight ? AppTheme.sakuraAccent : AppTheme.primaryIndigo;
    final bubbleColor = isRight
        ? (isDark ? const Color(0xFF211C22) : const Color(0xFFFDF6F4))
        : (isDark ? AppTheme.darkSurface : Colors.white);
    final borderColor = isActive
        ? accent
        : (isRight
              ? AppTheme.sakuraAccent.withValues(alpha: isDark ? 0.35 : 0.2)
              : (isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight));
    final speakerLabelColor = isRight
        ? (isDark ? const Color(0xFFFFA59D) : AppTheme.sakuraAccent)
        : (isDark ? const Color(0xFF9DBBFF) : AppTheme.primaryIndigo);
    final initial = line.speaker.trim().isNotEmpty
        ? line.speaker.trim()[0].toUpperCase()
        : '?';

    return Material(
      color: bubbleColor,
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(isRight ? 18 : 6),
        topRight: Radius.circular(isRight ? 6 : 18),
        bottomLeft: const Radius.circular(18),
        bottomRight: const Radius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isRight ? 18 : 6),
          topRight: Radius.circular(isRight ? 6 : 18),
          bottomLeft: const Radius.circular(18),
          bottomRight: const Radius.circular(18),
        ),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(isRight ? 18 : 6),
              topRight: Radius.circular(isRight ? 6 : 18),
              bottomLeft: const Radius.circular(18),
              bottomRight: const Radius.circular(18),
            ),
            border: Border.all(
              color: borderColor,
              width: isActive ? 1.7 : 1,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: AppTheme.primaryIndigo.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.28 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: speakerLabelColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line.speaker.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: speakerLabelColor,
                      ),
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isActive
                          ? accent
                          : accent.withValues(alpha: isDark ? 0.2 : 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isActive
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      size: 16,
                      color: isActive ? Colors.white : speakerLabelColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                line.ja,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  height: 1.45,
                  color: isDark ? Colors.white : AppTheme.primaryIndigo,
                ),
              ),
              if (showFurigana) ...[
                const SizedBox(height: 4),
                Text(
                  line.furigana,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.38,
                    color: isDark ? Colors.white60 : AppTheme.mutedTextLight,
                  ),
                ),
              ],
              if (showVi) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppTheme.primaryIndigo.withValues(alpha: 0.07),
                  ),
                ),
                Text(
                  line.vi,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.38,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF7BE8B7)
                        : AppTheme.matchaGreen,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
