import 'dart:math';
import 'package:flutter/material.dart';
import '../services/protocol.dart';

/// Nannos' round screen face. Port of apps/web/src/lib/nannos-face.ts.
class FacePainter extends CustomPainter {
  FacePainter({required this.expression, required this.style, required this.color, this.blink = 0, this.lookX = 0, this.lookY = 0});
  final Expression expression;
  final String style;
  final Color color;
  final double blink, lookX, lookY;

  @override
  void paint(Canvas canvas, Size sz) {
    final size = sz.shortestSide;
    final c = size / 2;
    canvas.drawCircle(
      Offset(c, c),
      c,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0xFF15131C), Color(0xFF050408)], center: Alignment(0, -0.2))
            .createShader(Rect.fromCircle(center: Offset(c, c), radius: c)),
    );
    var lx = lookX, ly = lookY;
    if (expression == Expression.thinking) {
      lx = 0.55;
      ly = -0.55;
    }
    if (expression == Expression.lookDown) ly = 0.75;
    final s = size * 0.11;
    final gap = size * 0.19;
    final ex = c + lx * size * 0.09;
    final ey = c - size * 0.02 + ly * size * 0.09;
    final glow = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.03);
    final fill = Paint()..color = color;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.28;

    for (final side in [-1, 1]) {
      final x = ex + side * gap;
      _eye(canvas, Offset(x, ey), s, side, glow, stroke..maskFilter = glow.maskFilter);
      _eye(canvas, Offset(x, ey), s, side, fill, stroke..maskFilter = null);
    }
    _mouth(canvas, size, ex, ey, s, gap, fill);
  }

  void _eye(Canvas canvas, Offset p, double s, int side, Paint paint, Paint stroke) {
    final e = expression;
    final open = 1 - blink;
    if (e == Expression.happy || (e == Expression.wink && side == 1)) {
      canvas.drawArc(Rect.fromCircle(center: p.translate(0, s * 0.25), radius: s * 0.6), pi * 1.15, pi * 0.7, false, stroke);
      return;
    }
    if (e == Expression.love) {
      _heart(canvas, p.translate(0, s * 0.1), s * 1.05, paint);
      return;
    }
    if (e == Expression.sleepy || (style == 'sleepy' && e == Expression.idle && open < 0.95)) {
      final path = Path()
        ..moveTo(p.dx - s * 0.55, p.dy + s * 0.1)
        ..quadraticBezierTo(p.dx, p.dy + s * 0.45, p.dx + s * 0.55, p.dy + s * 0.1);
      canvas.drawPath(path, stroke);
      return;
    }
    var w = s, h = s * 1.25;
    if (e == Expression.surprised) {
      w *= 1.2;
      h *= 1.25;
    }
    h *= max(0.08, open);
    canvas.save();
    if (e == Expression.angry || e == Expression.sad) {
      final tilt = (e == Expression.angry ? 1 : -1) * side;
      canvas.clipPath(Path()
        ..moveTo(p.dx - w, p.dy - h + tilt * s * 0.55)
        ..lineTo(p.dx + w, p.dy - h - tilt * s * 0.55)
        ..lineTo(p.dx + w, p.dy + h * 2)
        ..lineTo(p.dx - w, p.dy + h * 2)
        ..close());
    }
    if (e == Expression.smug) canvas.clipRect(Rect.fromLTWH(p.dx - w, p.dy - h * 0.1, w * 2, h * 2));
    switch (style) {
      case 'pill':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: w * 0.84, height: h * 1.1), Radius.circular(w * 0.42)), paint);
      case 'pixel':
        final px = s * 0.28;
        final rows = max(1, (4 * open).round());
        for (var i = 0; i < 3; i++) {
          for (var j = 0; j < rows; j++) {
            canvas.drawRect(Rect.fromLTWH(p.dx - px * 1.5 + i * px + 1, p.dy - rows * px / 2 + j * px + 1, px - 2, px - 2), paint);
          }
        }
      case 'star':
        if (open > 0.5) {
          _star(canvas, p, s * 0.75, paint);
        } else {
          canvas.drawOval(Rect.fromCenter(center: p, width: w, height: h), paint);
        }
      case 'heart':
        if (open > 0.5) {
          _heart(canvas, p.translate(0, s * 0.15), s * 0.95, paint);
        } else {
          canvas.drawOval(Rect.fromCenter(center: p, width: w, height: h), paint);
        }
      default:
        canvas.drawOval(Rect.fromCenter(center: p, width: w, height: h), paint);
    }
    canvas.restore();
    if (open > 0.6 && (style == 'round' || style == 'pill') && e != Expression.smug && paint.maskFilter == null) {
      canvas.drawCircle(p.translate(-s * 0.18, -s * 0.25), s * 0.13, Paint()..color = Colors.white.withValues(alpha: 0.85));
    }
  }

  void _mouth(Canvas canvas, double size, double ex, double ey, double s, double gap, Paint fill) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.18;
    final my = ey + size * 0.2;
    switch (expression) {
      case Expression.happy || Expression.love || Expression.wink:
        canvas.drawArc(Rect.fromCircle(center: Offset(ex, my - s * 0.35), radius: s * 0.5), pi * 0.15, pi * 0.7, false, p);
      case Expression.sad:
        canvas.drawArc(Rect.fromCircle(center: Offset(ex, my + s * 0.3), radius: s * 0.4), pi * 1.2, pi * 0.6, false, p);
      case Expression.surprised:
        canvas.drawOval(Rect.fromCenter(center: Offset(ex, my), width: s * 0.44, height: s * 0.6), p);
      case Expression.smug:
        canvas.drawPath(
            Path()
              ..moveTo(ex - s * 0.35, my)
              ..quadraticBezierTo(ex + s * 0.1, my + s * 0.2, ex + s * 0.45, my - s * 0.2),
            p);
      case Expression.angry:
        canvas.drawLine(Offset(ex - s * 0.35, my + s * 0.1), Offset(ex + s * 0.35, my + s * 0.1), p);
      case Expression.thinking:
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(Offset(ex + size * 0.22 + i * s * 0.45, ey - size * 0.22 - i * s * 0.35), s * (0.1 + i * 0.05), fill);
        }
      case Expression.sleepy:
        final tp = TextPainter(
          text: TextSpan(text: 'z', style: TextStyle(color: color, fontSize: s * 0.8, fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(ex + size * 0.24, ey - size * 0.28));
      default:
        break;
    }
    if (expression == Expression.happy || expression == Expression.love || expression == Expression.wink) {
      final blush = Paint()..color = const Color(0xFFFF6B8A).withValues(alpha: 0.35);
      canvas.drawOval(Rect.fromCenter(center: Offset(ex - gap - s * 0.3, ey + s * 1.1), width: s * 0.9, height: s * 0.44), blush);
      canvas.drawOval(Rect.fromCenter(center: Offset(ex + gap + s * 0.3, ey + s * 1.1), width: s * 0.9, height: s * 0.44), blush);
    }
  }

  void _heart(Canvas canvas, Offset p, double s, Paint paint) {
    final x = p.dx, y = p.dy;
    canvas.drawPath(
      Path()
        ..moveTo(x, y + s * 0.35)
        ..cubicTo(x - s * 1.1, y - s * 0.35, x - s * 0.45, y - s * 1.05, x, y - s * 0.45)
        ..cubicTo(x + s * 0.45, y - s * 1.05, x + s * 1.1, y - s * 0.35, x, y + s * 0.35),
      paint,
    );
  }

  void _star(Canvas canvas, Offset p, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = pi / 5 * i - pi / 2;
      final rr = i.isOdd ? r * 0.45 : r;
      final pt = Offset(p.dx + cos(a) * rr, p.dy + sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(FacePainter o) =>
      o.expression != expression || o.style != style || o.color != color || o.blink != blink || o.lookX != lookX || o.lookY != lookY;
}

/// Animated face with automatic blinking.
class NannosFace extends StatefulWidget {
  const NannosFace({super.key, required this.expression, this.style = 'round', this.color = const Color(0xFF5CF2FF), this.size = 120});
  final Expression expression;
  final String style;
  final Color color;
  final double size;
  @override
  State<NannosFace> createState() => _NannosFaceState();
}

class _NannosFaceState extends State<NannosFace> with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 170));
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    _loop();
  }

  Future<void> _loop() async {
    while (mounted) {
      await Future.delayed(Duration(milliseconds: 2000 + _rnd.nextInt(3200)));
      if (!mounted) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) == true) continue;
      await _blink.forward(from: 0);
      if (mounted) _blink.value = 0;
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Nannos looks ${widget.expression.name == 'lookDown' ? 'focused' : widget.expression.name}',
      child: AnimatedBuilder(
        animation: _blink,
        builder: (_, __) {
          final t = _blink.value;
          final b = t < 0.5 ? t * 2 : 2 - t * 2;
          return CustomPaint(
            size: Size.square(widget.size),
            painter: FacePainter(expression: widget.expression, style: widget.style, color: widget.color, blink: b),
          );
        },
      ),
    );
  }
}
