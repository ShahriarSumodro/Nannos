import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme.dart';

enum Outcome { win, lose, draw }

class GameResult {
  const GameResult(this.outcome, this.title, this.subtitle);
  final Outcome outcome;
  final String title, subtitle;
}

/// Drives the effects drawn over a game board: confetti, big flash words,
/// a board shake and the end-of-game card.
class FxController extends ChangeNotifier {
  int confettiId = 0, shakeId = 0, flashId = 0;
  String flashText = '';
  Color flashColor = C.coral;
  GameResult? result;

  void confetti() {
    confettiId++;
    notifyListeners();
  }

  void shake() {
    shakeId++;
    notifyListeners();
  }

  void flash(String text, {Color color = C.coral}) {
    flashText = text;
    flashColor = color;
    flashId++;
    notifyListeners();
  }

  void showResult(GameResult r) {
    result = r;
    if (r.outcome == Outcome.win) confettiId++;
    notifyListeners();
  }

  void clearResult() {
    if (result == null) return;
    result = null;
    notifyListeners();
  }
}

class FxLayer extends StatelessWidget {
  const FxLayer({super.key, required this.fx, required this.child, required this.onAgain, required this.onChangeLevel});
  final FxController fx;
  final Widget child;
  final VoidCallback onAgain, onChangeLevel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: fx,
      builder: (context, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          Shake(trigger: fx.shakeId, child: child),
          Positioned.fill(
            child: IgnorePointer(
              child: fx.flashId == 0 ? const SizedBox() : FlashWord(key: ValueKey(fx.flashId), text: fx.flashText, color: fx.flashColor),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: c)),
              child: fx.result == null ? const SizedBox() : ResultCard(key: ValueKey(fx.result), result: fx.result!, onAgain: onAgain, onChangeLevel: onChangeLevel),
            ),
          ),
          Positioned(
            left: -40,
            right: -40,
            top: -60,
            bottom: 0,
            child: IgnorePointer(child: fx.confettiId == 0 ? const SizedBox() : Confetti(key: ValueKey(fx.confettiId))),
          ),
        ],
      ),
    );
  }
}

/// Horizontal wobble whenever [trigger] changes.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});
  final int trigger;
  final Widget child;
  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) c.forward(from: 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        child: widget.child,
        builder: (_, child) => Transform.translate(offset: Offset(sin(c.value * pi * 7) * 9 * (1 - c.value), 0), child: child),
      );
}

/// A big word that pops over the board, then fades ("CHECK!", "+4", "Extra turn").
class FlashWord extends StatelessWidget {
  const FlashWord({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      builder: (_, t, __) {
        final scale = t < 0.35 ? Curves.elasticOut.transform(t / 0.35) : 1.0 + (t - 0.35) * 0.08;
        final opacity = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
        return Center(
          child: Opacity(
            opacity: opacity,
            child: Transform.rotate(
              angle: -0.05,
              child: Transform.scale(
                scale: 0.4 + 0.6 * scale,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 30, spreadRadius: 4)],
                  ),
                  child: Text(text, style: display(34, color: C.paper)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Falling confetti, plays once per key.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();
  final _bits = List.generate(90, (i) => _Bit(Random(i * 31 + DateTime.now().millisecond)));

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ConfettiPainter(c, _bits), size: Size.infinite);
}

class _Bit {
  _Bit(Random r)
      : x = r.nextDouble(),
        vx = (r.nextDouble() - 0.5) * 0.5,
        vy = -0.4 - r.nextDouble() * 0.6,
        spin = (r.nextDouble() - 0.5) * 18,
        size = 6 + r.nextDouble() * 7,
        round = r.nextBool(),
        color = const [C.coral, C.butter, C.mint, C.sky, C.lilac, C.blush, C.glow][r.nextInt(7)];
  final double x, vx, vy, spin, size;
  final bool round;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.a, this.bits) : super(repaint: a);
  final Animation<double> a;
  final List<_Bit> bits;

  @override
  void paint(Canvas canvas, Size size) {
    final t = a.value * 2.2;
    final fade = a.value < 0.75 ? 1.0 : (1 - (a.value - 0.75) / 0.25);
    for (final b in bits) {
      final x = (b.x + b.vx * t) * size.width;
      final y = size.height * (0.35 + b.vy * t + 0.9 * t * t);
      final p = Paint()..color = b.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin * t);
      if (b.round) {
        canvas.drawCircle(Offset.zero, b.size / 2.4, p);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size * 0.5), const Radius.circular(2)), p);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// One-shot spark burst, for captures, completed boxes and matches. Give it a fresh key to replay.
class Sparkle extends StatelessWidget {
  const Sparkle({super.key, this.color = C.butter, this.count = 10});
  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => t >= 1 ? const SizedBox() : CustomPaint(painter: _SparkPainter(t, color, count), size: Size.infinite),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.t, this.color, this.count);
  final double t;
  final Color color;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide * (0.15 + 0.6 * t);
    final paint = Paint()
      ..color = color.withValues(alpha: 1 - t)
      ..strokeWidth = 3.5 * (1 - t) + 1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final ang = i * 2 * pi / count + 0.3;
      final dir = Offset(cos(ang), sin(ang));
      canvas.drawLine(center + dir * r * 0.55, center + dir * r, paint);
    }
    canvas.drawCircle(center, size.shortestSide * 0.35 * t, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * (1 - t)
      ..color = color.withValues(alpha: (1 - t) * 0.8));
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}

/// Soft pulsing glow, used for check, hints and "your turn" cues.
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.color, this.radius = 12});
  final Color color;
  final double radius;
  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: RadialGradient(colors: [widget.color.withValues(alpha: 0.55 + 0.35 * c.value), widget.color.withValues(alpha: 0)]),
            ),
          ),
        ),
      );
}

class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.result, required this.onAgain, required this.onChangeLevel});
  final GameResult result;
  final VoidCallback onAgain, onChangeLevel;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (result.outcome) {
      Outcome.win => (Icons.emoji_events_rounded, C.butter),
      Outcome.lose => (Icons.sentiment_dissatisfied_rounded, C.blush),
      Outcome.draw => (Icons.handshake_rounded, C.sky),
    };
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(color: C.cream.withValues(alpha: 0.78), borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(18),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        decoration: BoxDecoration(
          color: C.paper,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: C.ink, width: 2),
          boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 6))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, t, child) => Transform.scale(scale: t, child: child),
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 2)),
              child: Icon(icon, size: 42, color: C.ink),
            ),
          ),
          const SizedBox(height: 14),
          Text(result.title, style: display(28), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(result.subtitle, style: const TextStyle(color: C.muted, fontSize: 15), textAlign: TextAlign.center),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(onPressed: onAgain, icon: const Icon(Icons.replay_rounded), label: const Text('Play again')),
          ),
          const SizedBox(height: 6),
          TextButton(onPressed: onChangeLevel, child: const Text('Change level')),
        ]),
      ),
    );
  }
}
