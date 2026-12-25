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

  @override
  Widget build(BuildContext context) {
    final level = ref.watch(appSettingsProvider.select((s) => s.preferredLevel));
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
          final current = dialogues[_selectedIdx.clamp(0, dialogues.length - 1)];
          final done = _completedIds.contains(current.id);

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: List.generate(dialogues.length, (i) {
                    final d = dialogues[i];
                    final selected = i == _selectedIdx;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('Bài ${d.lessonNumber}: ${d.topic}'),
                        selected: selected,
                        onSelected: (_) {
                          _stopPlayback();
                          setState(() => _selectedIdx = i);
                        },
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    PremiumSurfaceCard(
                      radius: 20,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.titleVi,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            current.contextVi,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          SoftBadge(
                            label: 'Mẫu chính: ${current.keyPattern}',
                            color: AppTheme.sakuraAccent,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (_activeLine == null)
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.sakuraAccent,
                                  ),
                                  onPressed: () => _playAll(current),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Phát cả đoạn'),
                                )
                              else
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.primaryIndigo,
                                  ),
                                  onPressed: _stopPlayback,
                                  icon: const Icon(Icons.stop_rounded),
                                  label: const Text('Dừng phát'),
                                ),
                              FilterChip(
                                label: Text(
                                  'Furigana',
                                  style: TextStyle(
                                    color: _showFurigana ? Colors.white : null,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                selected: _showFurigana,
                                onSelected: (v) =>
                                    setState(() => _showFurigana = v),
                              ),
                              FilterChip(
                                label: Text(
                                  'Nghĩa Việt',
                                  style: TextStyle(
                                    color: _showVi ? Colors.white : null,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                selected: _showVi,
                                onSelected: (v) => setState(() => _showVi = v),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.speed_rounded, size: 16),
                                label: Text(
                                  _slowMode ? '0.75x Chậm' : '1.0x Chuẩn',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                onPressed: () =>
                                    setState(() => _slowMode = !_slowMode),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(current.lines.length, (i) {
                      final line = current.lines[i];
                      final isActive = _activeLine == i;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PremiumSurfaceCard(
                          radius: 18,
                          padding: const EdgeInsets.all(14),
                          onTap: () {
                            _stopPlayback();
                            setState(() => _activeLine = i);
                            ref.read(ttsServiceProvider).speak(
                              line.ja,
                              rate: _slowMode ? 0.36 : 0.52,
                            );
                          },
                          child: Container(
                            decoration: isActive
                                ? BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: AppTheme.sakuraAccent,
                                        width: 3,
                                      ),
                                    ),
                                  )
                                : null,
                            padding: isActive
                                ? const EdgeInsets.only(left: 10)
                                : EdgeInsets.zero,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        line.speaker.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.sakuraAccent,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        line.ja,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                      if (_showFurigana) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          line.furigana,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                      if (_showVi) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          line.vi,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.matchaGreen,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => ref
                                      .read(ttsServiceProvider)
                                      .speak(line.ja),
                                  icon: const Icon(Icons.volume_up_rounded),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.matchaGreen,
                      ),
                      onPressed: done
                          ? null
                          : () {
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
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        done ? 'Đã nhận +20 XP ✓' : 'Hoàn thành (+20 XP)',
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
