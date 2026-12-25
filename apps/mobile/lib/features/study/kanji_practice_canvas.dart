import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kanji_item.dart';
import '../providers/app_providers.dart';

class KanjiPracticeCanvasScreen extends ConsumerStatefulWidget {
  const KanjiPracticeCanvasScreen({
    super.key,
    required this.items,
    required this.initialIndex,
  });

  final List<KanjiItem> items;
  final int initialIndex;

  @override
  ConsumerState<KanjiPracticeCanvasScreen> createState() =>
      _KanjiPracticeCanvasScreenState();
}

class _KanjiPracticeCanvasScreenState
    extends ConsumerState<KanjiPracticeCanvasScreen> {
  late int _index;
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];
  bool _showGuide = true;
  Color _inkColor = AppTheme.primaryIndigo;
  final double _strokeWidth = 11.0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.items.length - 1);
  }

  KanjiItem get _current => widget.items[_index];

  void _clear() {
    setState(() {
      _strokes.clear();
      _currentStroke = [];
    });
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.removeLast());
  }

  void _goTo(int nextIndex) {
    setState(() {
      _index = nextIndex;
      _strokes.clear();
      _currentStroke = [];
    });
    final ttsText = _current.examples.isNotEmpty
        ? _current.examples.first.word
        : _current.character;
    ref.read(ttsServiceProvider).speak(ttsText);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final level = ref.watch(appSettingsProvider.select((s) => s.preferredLevel));
    const inkOptions = [
      (label: 'Indigo', color: AppTheme.primaryIndigo),
      (label: 'Mực đen', color: Color(0xFF1A1A1A)),
      (label: 'Đỏ Đô', color: AppTheme.sakuraAccent),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Tập viết Kanji $level'),
        actions: [
          IconButton(
            tooltip: _showGuide ? 'Ẩn chữ mẫu' : 'Hiện chữ mẫu',
            onPressed: () => setState(() => _showGuide = !_showGuide),
            icon: Icon(
              _showGuide ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: Column(
            children: [
              PremiumSurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primaryIndigo, AppTheme.indigoSoft],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _current.character,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                _current.hanViet,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.sakuraAccent,
                                    ),
                              ),
                              const SizedBox(width: 8),
                              SoftBadge(
                                label: '${_strokes.length}/${_current.strokeCount} nét',
                                color: AppTheme.matchaGreen,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _current.meaningVi,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () {
                        final ttsText = _current.examples.isNotEmpty
                            ? _current.examples.first.word
                            : _current.character;
                        ref.read(ttsServiceProvider).speak(ttsText);
                      },
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text(
                    'Mực viết:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  for (final opt in inkOptions)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _inkColor = opt.color),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: opt.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _inkColor == opt.color
                                  ? AppTheme.warmAmber
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (_current.topic != null)
                    SoftBadge(
                      label: _current.topic!,
                      color: AppTheme.primaryIndigo,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.darkSurface
                            : const Color(0xFFFFFDF8),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: AppTheme.sakuraAccent.withValues(alpha: 0.35),
                          width: 2,
                        ),
                        boxShadow: AppTheme.softShadow(context),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: GestureDetector(
                          onPanStart: (details) => setState(
                            () => _currentStroke = [details.localPosition],
                          ),
                          onPanUpdate: (details) => setState(
                            () => _currentStroke = [
                              ..._currentStroke,
                              details.localPosition,
                            ],
                          ),
                          onPanEnd: (_) {
                            if (_currentStroke.isNotEmpty) {
                              setState(() {
                                _strokes.add(_currentStroke);
                                _currentStroke = [];
                              });
                            }
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(painter: _KanjiGridPainter()),
                              if (_showGuide)
                                Center(
                                  child: Text(
                                    _current.character,
                                    style: TextStyle(
                                      fontSize: 205,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.grey.withValues(alpha: 0.18),
                                    ),
                                  ),
                                ),
                              CustomPaint(
                                painter: _KanjiStrokePainter(
                                  strokes: _strokes,
                                  currentStroke: _currentStroke,
                                  color: isDark &&
                                          _inkColor == const Color(0xFF1A1A1A)
                                      ? Colors.white
                                      : _inkColor,
                                  strokeWidth: _strokeWidth,
                                ),
                              ),
                              const Positioned(
                                right: 14,
                                bottom: 14,
                                child: IgnorePointer(
                                  child: Opacity(
                                    opacity: 0.55,
                                    child: HankoStamp(text: '漢字', size: 34),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              PremiumSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                radius: 18,
                child: Row(
                  children: [
                    IconButton.outlined(
                      tooltip: 'Hoàn tác',
                      onPressed: _strokes.isEmpty ? null : _undo,
                      icon: const Icon(Icons.undo_rounded),
                    ),
                    const SizedBox(width: 6),
                    IconButton.outlined(
                      tooltip: 'Xóa bảng',
                      onPressed: _strokes.isEmpty ? null : _clear,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${_index + 1} / ${widget.items.length}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: _index < widget.items.length - 1
                          ? () => _goTo(_index + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KanjiGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.sakuraAccent.withValues(alpha: 0.16)
      ..strokeWidth = 1.2;

    final midX = size.width / 2;
    final midY = size.height / 2;
    const dash = 8.0;
    const gap = 6.0;

    for (double y = 0; y < size.height; y += dash + gap) {
      canvas.drawLine(
        Offset(midX, y),
        Offset(midX, (y + dash).clamp(0, size.height)),
        paint,
      );
    }
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(
        Offset(x, midY),
        Offset((x + dash).clamp(0, size.width), midY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _KanjiStrokePainter extends CustomPainter {
  _KanjiStrokePainter({
    required this.strokes,
    required this.currentStroke,
    required this.color,
    required this.strokeWidth,
  });

  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in [...strokes, currentStroke]) {
      if (stroke.length < 2) {
        if (stroke.length == 1) {
          canvas.drawCircle(
            stroke.first,
            strokeWidth / 2,
            paint..style = PaintingStyle.fill,
          );
          paint.style = PaintingStyle.stroke;
        }
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _KanjiStrokePainter oldDelegate) => true;
}
