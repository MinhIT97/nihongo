import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kana_item.dart';
import '../providers/app_providers.dart';

class KanaPracticeCanvasScreen extends ConsumerStatefulWidget {
  const KanaPracticeCanvasScreen({
    super.key,
    required this.items,
    required this.initialIndex,
  });

  final List<KanaItem> items;
  final int initialIndex;

  @override
  ConsumerState<KanaPracticeCanvasScreen> createState() => _KanaPracticeCanvasScreenState();
}

class _KanaPracticeCanvasScreenState extends ConsumerState<KanaPracticeCanvasScreen> {
  late int _index;
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];
  bool _showGuide = true;
  Color _inkColor = AppTheme.primaryIndigo;
  double _strokeWidth = 13.0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.items.length - 1);
  }

  KanaItem get _current => widget.items[_index];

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
    ref.read(ttsServiceProvider).speak(_current.char);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const inkOptions = [
      (label: 'Indigo', color: AppTheme.primaryIndigo),
      (label: 'Mực đen', color: Color(0xFF1A1A1A)),
      (label: 'Đỏ Đô', color: AppTheme.sakuraAccent),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Tập viết ${_current.type == 'hiragana' ? 'Hiragana' : 'Katakana'}'),
        actions: [
          IconButton(
            tooltip: _showGuide ? 'Ẩn chữ mẫu' : 'Hiện chữ mẫu',
            onPressed: () => setState(() => _showGuide = !_showGuide),
            icon: Icon(_showGuide ? Icons.visibility_rounded : Icons.visibility_off_rounded),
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
                        _current.char,
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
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
                                _current.romaji.toUpperCase(),
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              SoftBadge(label: '${_current.strokeCount} nét', color: AppTheme.sakuraAccent),
                            ],
                          ),
                          if (_current.mnemonic != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _current.mnemonic!,
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => ref.read(ttsServiceProvider).speak(_current.char),
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Brush Ink & Size selector
              Row(
                children: [
                  const Text('Mực bút:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  const SizedBox(width: 8),
                  ...inkOptions.map((opt) {
                    final active = _inkColor == opt.color;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _inkColor = opt.color),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: opt.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: active ? AppTheme.warmAmber : Colors.white,
                              width: active ? 3 : 1.5,
                            ),
                            boxShadow: active
                                ? [BoxShadow(color: opt.color.withValues(alpha: 0.4), blurRadius: 8)]
                                : null,
                          ),
                        ),
                      ),
                    );
                  }),
                  const Spacer(),
                  ChoiceChip(
                    label: Text(_strokeWidth > 10 ? 'Nét đậm' : 'Nét mảnh'),
                    selected: _strokeWidth > 10,
                    onSelected: (v) => setState(() => _strokeWidth = v ? 14.0 : 8.5),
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
                        color: isDark ? AppTheme.darkSurface : const Color(0xFFFFFDF8),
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
                          onPanStart: (details) => setState(() => _currentStroke = [details.localPosition]),
                          onPanUpdate: (details) => setState(
                            () => _currentStroke = [..._currentStroke, details.localPosition],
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
                              CustomPaint(painter: _GenkouyoushiPainter()),
                              if (_showGuide)
                                Center(
                                  child: Text(
                                    _current.char,
                                    style: TextStyle(
                                      fontSize: 210,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.grey.withValues(alpha: 0.19),
                                    ),
                                  ),
                                ),
                              CustomPaint(
                                painter: _BrushStrokePainter(
                                  strokes: _strokes,
                                  currentStroke: _currentStroke,
                                  color: isDark && _inkColor == const Color(0xFF1A1A1A)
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
                                    child: HankoStamp(text: '書道', size: 34),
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      onPressed: _index < widget.items.length - 1 ? () => _goTo(_index + 1) : null,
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

class _GenkouyoushiPainter extends CustomPainter {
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
      canvas.drawLine(Offset(midX, y), Offset(midX, (y + dash).clamp(0, size.height)), paint);
    }
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, midY), Offset((x + dash).clamp(0, size.width), midY), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BrushStrokePainter extends CustomPainter {
  _BrushStrokePainter({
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
          canvas.drawCircle(stroke.first, strokeWidth / 2, paint..style = PaintingStyle.fill);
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
  bool shouldRepaint(covariant _BrushStrokePainter oldDelegate) => true;
}
