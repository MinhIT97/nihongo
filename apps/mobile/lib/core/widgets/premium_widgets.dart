import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Nút / thẻ có phản hồi nhún nhẹ khi chạm (tactile micro-interaction).
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            },
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Card nổi nhẹ theo phong cách Washi + viền tinh tế + phản hồi chạm.
class PremiumSurfaceCard extends StatelessWidget {
  const PremiumSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.radius = 22,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ?? (isDark ? AppTheme.darkSurface : Colors.white);
    final effectiveBorder = borderColor ?? (isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight);

    final content = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: effectiveBorder, width: 1),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Padding(padding: padding, child: child),
      ),
    );

    if (onTap == null) return content;
    return PressableScale(onTap: onTap, child: content);
  }
}

/// Con dấu đỏ Nhật Bản (Hanko / 判子) tạo điểm nhấn tinh tế.
class HankoStamp extends StatelessWidget {
  const HankoStamp({
    super.key,
    required this.text,
    this.color = AppTheme.sakuraAccent,
    this.size = 38,
    this.angle = -0.1,
  });

  final String text;
  final Color color;
  final double size;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.78), width: 1.8),
        ),
        child: Container(
          padding: EdgeInsets.all(size * 0.08),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: color.withValues(alpha: 0.45), width: 0.8),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              textAlign: TextAlign.center,
              softWrap: false,
              style: TextStyle(
                color: color,
                fontSize: size * 0.34,
                fontWeight: FontWeight.w900,
                height: 1.08,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Họa tiết sóng Nhật Bản Seigaiha (青海波) vẽ bằng vector siêu nét.
class SeigaihaPainter extends CustomPainter {
  SeigaihaPainter({this.color = Colors.white, this.opacity = 0.055});

  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const r = 24.0;
    const dx = r * 2;
    const dy = r * 0.85;

    for (var row = 0; row * dy < size.height + r; row++) {
      final xOffset = (row % 2 == 1) ? r : 0.0;
      for (var col = -1; col * dx < size.width + dx; col++) {
        final center = Offset(col * dx + xOffset, row * dy);
        for (var ring = 1; ring <= 3; ring++) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: (r / 3) * ring),
            math.pi,
            math.pi,
            false,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant SeigaihaPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}

/// Minh họa núi Phú Sĩ & mặt trời tối giản cho Hero Card.
class FujiHorizonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sunPaint = Paint()
      ..color = AppTheme.sakuraAccent.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.28), 36, sunPaint);

    final mountainPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width * 0.42, size.height)
      ..lineTo(size.width * 0.68, size.height * 0.44)
      ..lineTo(size.width * 0.76, size.height * 0.44)
      ..lineTo(size.width * 1.02, size.height)
      ..close();
    canvas.drawPath(path, mountainPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Vòng tròn tiến độ mục tiêu hàng ngày.
class DailyGoalRing extends StatelessWidget {
  const DailyGoalRing({
    super.key,
    required this.progress,
    required this.centerText,
    required this.subText,
    this.size = 82,
  });

  final double progress;
  final String centerText;
  final String subText;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoalRingPainter(progress: progress.clamp(0.0, 1.0)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                subText,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalRingPainter extends CustomPainter {
  _GoalRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 5;

    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;

    final progressPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFCA62), Color(0xFFFF6E5A)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GoalRingPainter oldDelegate) => oldDelegate.progress != progress;
}

/// Dải lịch sử học 7 ngày gần nhất.
class WeeklyStreakStrip extends StatelessWidget {
  const WeeklyStreakStrip({super.key, required this.countsByDate});

  final Map<String, int> countsByDate;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    const weekdayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: days.map((dt) {
        final key =
            '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
        final count = countsByDate[key] ?? 0;
        final isToday = dt.day == today.day && dt.month == today.month && dt.year == today.year;
        final active = count > 0;
        final label = weekdayLabels[dt.weekday - 1];

        return Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                color: isToday ? AppTheme.sakuraAccent : AppTheme.mutedTextLight,
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: active
                    ? AppTheme.sakuraAccent
                    : (isToday
                        ? AppTheme.primaryIndigo.withValues(alpha: 0.08)
                        : Colors.grey.withValues(alpha: 0.08)),
                shape: BoxShape.circle,
                border: isToday && !active
                    ? Border.all(color: AppTheme.sakuraAccent.withValues(alpha: 0.6), width: 1.5)
                    : null,
              ),
              alignment: Alignment.center,
              child: active
                  ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                  : Text(
                      '${dt.day}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isToday ? AppTheme.sakuraAccent : AppTheme.mutedTextLight,
                      ),
                    ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

/// Nhãn badge nhỏ tinh tế.
class SoftBadge extends StatelessWidget {
  const SoftBadge({
    super.key,
    required this.label,
    this.color = AppTheme.primaryIndigo,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
