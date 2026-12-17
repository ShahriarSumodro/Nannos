import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/reversi.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class ReversiScreen extends StatefulWidget {
  const ReversiScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Expert'];
  @override
  State<ReversiScreen> createState() => _S();
}

class _S extends State<ReversiScreen> {
  var g = Reversi();
  final fx = FxController();
  var busy = false, over = false;
  var says = 'You are coral. Trap my discs between yours!';
  int? last;
  var delays = <int, int>{}; // square → flip delay in ms
  var round = 0;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('reversi', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  int _dist(int a, int b) => max((a ~/ 8 - b ~/ 8).abs(), (a % 8 - b % 8).abs());

  Future<int> _place(int sq, int who) async {
    final flipped = g.flips(sq, who);
    setState(() {
      delays = {for (final f in flipped) f: 120 + _dist(f, sq) * 70};
      g.play(sq, who);
      last = sq;
    });
    Sound.play(Sfx.pop);
    HapticFeedback.lightImpact();
    for (var i = 0; i < min(flipped.length, 6); i++) {
      Future.delayed(Duration(milliseconds: 140 + i * 70), () => Sound.play(Sfx.flip, volume: 0.3));
    }
    await Future.delayed(Duration(milliseconds: 420 + (delays.values.fold(0, max))));
    return flipped.length;
  }

  Future<void> _tap(int sq) async {
    if (busy || over) return;
    if (g.flips(sq, 1).isEmpty) {
      if (g.b[sq] == 0) {
        Sound.play(Sfx.error, volume: 0.3);
        fx.shake();
        setState(() => says = 'That flips nothing. Look for the dots!');
      }
      return;
    }
    busy = true;
    final n = await _place(sq, 1);
    if (!mounted) return;
    if (Reversi.isCorner(sq)) {
      fx.flash('Corner!', color: C.success);
      hub.game('reversi', GameMoment.playerGreatMove);
      setState(() => says = 'Not my corner! That\'s a strong spot.');
    } else if (n >= 4) {
      fx.flash('+$n', color: C.coralDeep);
      hub.game('reversi', GameMoment.playerCaptured);
      setState(() => says = '$n of my discs?! Rude.');
    } else {
      hub.game('reversi', GameMoment.nannosThinking);
      setState(() => says = 'Thinking…');
    }
    await _nannosLoop();
  }

  /// Nannos plays (possibly several times if you have to pass).
  Future<void> _nannosLoop() async {
    while (mounted) {
      if (_end()) return;
      if (g.moves(2).isEmpty) {
        fx.flash('Nannos passes', color: C.lilac);
        setState(() => says = 'I have no moves. Your turn again!');
        hub.game('reversi', GameMoment.playerTurn);
        busy = false;
        return;
      }
      await Future.delayed(const Duration(milliseconds: 500));
      final t0 = DateTime.now();
      final m = await compute(reversiMove, <String, Object>{'b': List<int>.from(g.b), 'level': widget.level});
      final spent = DateTime.now().difference(t0);
      if (spent < const Duration(milliseconds: 400)) await Future.delayed(const Duration(milliseconds: 400) - spent);
      if (!mounted) return;
      final n = await _place(m, 2);
      if (!mounted || _end()) return;
      if (Reversi.isCorner(m)) {
        fx.flash('Corner!', color: C.ink);
        hub.game('reversi', GameMoment.nannosCaptured);
        setState(() => says = 'Mine! Corners never flip back.');
      } else if (n >= 4) {
        hub.game('reversi', GameMoment.nannosCaptured);
        setState(() => says = 'Flip, flip, flip! $n for me.');
      } else {
        hub.game('reversi', GameMoment.playerTurn);
        setState(() => says = 'Your move.');
      }
      if (g.moves(1).isNotEmpty) {
        busy = false;
        return;
      }
      fx.flash('You pass', color: C.sky);
      setState(() => says = 'No moves for you… I go again!');
      await Future.delayed(const Duration(milliseconds: 900));
    }
  }

  bool _end() {
    if (!g.over) return false;
    over = true;
    busy = false;
    final w = g.winner;
    final o = w == 1 ? Outcome.win : (w == 2 ? Outcome.lose : Outcome.draw);
    setState(() => says = switch (o) { Outcome.win => 'You out-flipped me!', Outcome.lose => 'The board is mine!', Outcome.draw => 'Exactly even. Wow.' });
    hub.game('reversi', switch (o) { Outcome.win => GameMoment.playerWins, Outcome.lose => GameMoment.nannosWins, Outcome.draw => GameMoment.draw });
    GameStats.record('reversi', widget.level, o);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : (o == Outcome.lose ? Sfx.lose : Sfx.draw));
      fx.showResult(GameResult(o, o == Outcome.win ? 'You win!' : (o == Outcome.lose ? 'Nannos wins' : 'Draw'), 'Final discs: you ${g.count(1)} · Nannos ${g.count(2)}'));
    });
    return true;
  }

  void _reset() {
    fx.clearResult();
    setState(() {
      g = Reversi();
      busy = over = false;
      last = null;
      delays = {};
      round++;
      says = 'New board. You start!';
    });
    Sound.play(Sfx.pop);
    hub.game('reversi', GameMoment.start);
  }

  @override
  Widget build(BuildContext context) {
    final hints = busy || over ? <int>{} : g.moves(1).toSet();
    return GameScaffold(
      title: 'Reversi',
      says: says,
      levelName: ReversiScreen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      header: ScoreLine(you: g.count(1), nannos: g.count(2), yourTurn: over ? null : !busy),
      board: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF2F8F6B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: C.ink, width: 2.5),
            boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
          ),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8, mainAxisSpacing: 3, crossAxisSpacing: 3),
            itemCount: 64,
            itemBuilder: (_, sq) => Semantics(
              button: true,
              label: 'Row ${sq ~/ 8 + 1} column ${sq % 8 + 1}, ${['empty', 'yours', 'Nannos'][g.b[sq]]}',
              child: GestureDetector(
                onTap: () => _tap(sq),
                child: Container(
                  decoration: BoxDecoration(
                    color: sq == last ? const Color(0xFF47B08A) : const Color(0xFF3AA37C),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    if (hints.contains(sq))
                      FractionallySizedBox(
                        widthFactor: 0.28,
                        heightFactor: 0.28,
                        child: Container(decoration: BoxDecoration(color: C.cream.withValues(alpha: 0.6), shape: BoxShape.circle)),
                      ),
                    if (g.b[sq] != 0)
                      FractionallySizedBox(
                        widthFactor: 0.82,
                        heightFactor: 0.82,
                        child: _Disc(key: ValueKey('$round-$sq'), who: g.b[sq], delayMs: delays[sq] ?? 0),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New game'))],
    );
  }
}

/// A disc that pops in when placed and flips in 3D when its colour changes.
class _Disc extends StatefulWidget {
  const _Disc({super.key, required this.who, required this.delayMs});
  final int who, delayMs;
  @override
  State<_Disc> createState() => _DiscState();
}

class _DiscState extends State<_Disc> with TickerProviderStateMixin {
  late final pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();
  late final flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 380), value: 1);
  late int shown = widget.who, from = widget.who;

  @override
  void didUpdateWidget(_Disc old) {
    super.didUpdateWidget(old);
    if (old.who != widget.who) {
      from = shown;
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) flip.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    pop.dispose();
    flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([pop, flip]),
      builder: (_, __) {
        final t = flip.value;
        shown = t < 0.5 ? from : widget.who;
        final angle = t * pi;
        final lift = sin(t * pi) * 0.25;
        return Transform.scale(
          scale: Curves.easeOutBack.transform(pop.value) * (1 + lift),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateY(angle),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.4),
                  colors: shown == 1 ? [const Color(0xFFFF9C83), C.coral] : [const Color(0xFF4A3F6B), C.ink],
                ),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 2))],
              ),
            ),
          ),
        );
      },
    );
  }
}
