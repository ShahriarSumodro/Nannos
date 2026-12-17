import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/dots_boxes.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class DotsScreen extends StatefulWidget {
  const DotsScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Expert'];
  @override
  State<DotsScreen> createState() => _S();
}

class _S extends State<DotsScreen> {
  var g = DotsBoxes();
  final fx = FxController();
  var busy = false, over = false;
  var says = 'Draw a line. Close a box to score and go again!';
  int? lastEdge, pressed;
  var round = 0;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('dots', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  List<int> _draw(int e, int who) {
    late List<int> done;
    setState(() {
      done = g.play(e, who);
      lastEdge = e;
    });
    if (done.isEmpty) {
      Sound.play(Sfx.line);
      HapticFeedback.selectionClick();
    } else {
      Future.delayed(const Duration(milliseconds: 160), () => Sound.play(Sfx.box));
      HapticFeedback.mediumImpact();
    }
    return done;
  }

  Future<void> _tap(int e) async {
    if (busy || over || g.edges[e] != 0) return;
    final done = _draw(e, 1);
    if (_end()) return;
    if (done.isNotEmpty) {
      fx.flash(done.length > 1 ? 'Double! Go again' : 'Box! Go again', color: C.coralDeep);
      hub.game('dots', GameMoment.playerCaptured);
      setState(() => says = done.length > 1 ? 'Two boxes at once?!' : 'You got a box. Your turn again.');
      return;
    }
    busy = true;
    hub.game('dots', GameMoment.nannosThinking);
    setState(() => says = 'My turn…');
    await _nannos();
  }

  Future<void> _nannos() async {
    var streak = 0;
    while (mounted) {
      await Future.delayed(Duration(milliseconds: streak == 0 ? 650 : 420));
      if (!mounted) return;
      final e = await Future(() => g.bestMove(widget.level));
      if (!mounted) return;
      final done = _draw(e, 2);
      if (_end()) return;
      if (done.isEmpty) break;
      streak += done.length;
      hub.game('dots', GameMoment.nannosCaptured);
      setState(() => says = streak > 2 ? 'Chain reaction! $streak boxes!' : 'Mine! And I go again.');
    }
    if (!mounted) return;
    if (streak >= 3) fx.flash('+$streak for Nannos', color: C.ink);
    busy = false;
    hub.game('dots', GameMoment.playerTurn);
    setState(() => says = streak > 0 ? 'Your turn. Careful with that third side…' : 'Your turn. Don\'t give me a box!');
  }

  bool _end() {
    if (!g.over) return false;
    over = true;
    busy = false;
    final a = g.score(1), n = g.score(2);
    final o = a > n ? Outcome.win : (n > a ? Outcome.lose : Outcome.draw);
    setState(() => says = switch (o) { Outcome.win => 'You boxed me in!', Outcome.lose => 'My boxes, my rules!', Outcome.draw => 'Eight each. Perfectly balanced.' });
    hub.game('dots', switch (o) { Outcome.win => GameMoment.playerWins, Outcome.lose => GameMoment.nannosWins, Outcome.draw => GameMoment.draw });
    GameStats.record('dots', widget.level, o);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : (o == Outcome.lose ? Sfx.lose : Sfx.draw));
      fx.showResult(GameResult(o, o == Outcome.win ? 'You win!' : (o == Outcome.lose ? 'Nannos wins' : 'Draw'), 'Boxes: you $a · Nannos $n'));
    });
    return true;
  }

  void _reset() {
    fx.clearResult();
    setState(() {
      g = DotsBoxes();
      busy = over = false;
      lastEdge = null;
      round++;
      says = 'Fresh grid. You start!';
    });
    Sound.play(Sfx.pop);
    hub.game('dots', GameMoment.start);
  }

  @override
  Widget build(BuildContext context) {
    const n = DotsBoxes.n;
    return GameScaffold(
      title: 'Dots & Boxes',
      says: says,
      levelName: DotsScreen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      maxBoardWidth: 440,
      header: ScoreLine(you: g.score(1), nannos: g.score(2), yourTurn: over ? null : !busy),
      board: AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: C.paper,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: C.ink, width: 2.5),
            boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
          ),
          child: LayoutBuilder(builder: (context, box) {
            final pad = box.maxWidth * 0.09;
            final cell = (box.maxWidth - pad * 2) / n;
            final hit = cell * 0.36;
            final thick = cell * 0.085;
            Offset dot(int r, int c) => Offset(pad + c * cell, pad + r * cell);
            Widget edge(int e, Offset a, bool horizontal) {
              final who = g.edges[e];
              final color = who == 1 ? C.coral : (who == 2 ? C.ink : (pressed == e ? C.coral.withValues(alpha: 0.35) : C.line.withValues(alpha: 0.7)));
              return Positioned(
                left: horizontal ? a.dx : a.dx - hit / 2,
                top: horizontal ? a.dy - hit / 2 : a.dy,
                width: horizontal ? cell : hit,
                height: horizontal ? hit : cell,
                child: Semantics(
                  button: true,
                  label: '${horizontal ? 'Horizontal' : 'Vertical'} line ${e + 1}${who == 0 ? '' : ', drawn'}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => setState(() => pressed = e),
                    onTapCancel: () => setState(() => pressed = null),
                    onTapUp: (_) {
                      setState(() => pressed = null);
                      _tap(e);
                    },
                    child: Center(
                      child: who == 0
                          ? Container(
                              width: horizontal ? cell - thick : thick * 0.6,
                              height: horizontal ? thick * 0.6 : cell - thick,
                              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(thick)),
                            )
                          : TweenAnimationBuilder<double>(
                              key: ValueKey('$round-$e'),
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              builder: (_, t, __) => Container(
                                width: horizontal ? (cell - thick) * t : thick,
                                height: horizontal ? thick : (cell - thick) * t,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(thick),
                                  boxShadow: e == lastEdge ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 10, spreadRadius: 1)] : null,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              );
            }

            return Stack(children: [
              // Boxes
              for (var bx = 0; bx < n * n; bx++)
                Positioned(
                  left: dot(bx ~/ n, bx % n).dx + thick,
                  top: dot(bx ~/ n, bx % n).dy + thick,
                  width: cell - thick * 2,
                  height: cell - thick * 2,
                  child: g.boxes[bx] == 0
                      ? (g.sides(bx) == 3 && !over
                          ? Container(
                              decoration: BoxDecoration(color: C.butter.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(10)),
                            )
                          : const SizedBox())
                      : Stack(alignment: Alignment.center, children: [
                          TweenAnimationBuilder<double>(
                            key: ValueKey('b$round-$bx'),
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.elasticOut,
                            builder: (_, t, c) => Transform.scale(scale: t, child: c),
                            child: Container(
                              decoration: BoxDecoration(
                                color: g.boxes[bx] == 1 ? C.blush : C.lilac,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(g.boxes[bx] == 1 ? Icons.person_rounded : Icons.smart_toy_rounded, size: cell * 0.38, color: C.ink),
                            ),
                          ),
                          Sparkle(key: ValueKey('s$round-$bx'), color: g.boxes[bx] == 1 ? C.coral : C.ink),
                        ]),
                ),
              // Edges
              for (var r = 0; r <= n; r++)
                for (var c = 0; c < n; c++) edge(DotsBoxes.h(r, c), dot(r, c), true),
              for (var r = 0; r < n; r++)
                for (var c = 0; c <= n; c++) edge(DotsBoxes.v(r, c), dot(r, c), false),
              // Dots
              for (var r = 0; r <= n; r++)
                for (var c = 0; c <= n; c++)
                  Positioned(
                    left: dot(r, c).dx - thick * 0.95,
                    top: dot(r, c).dy - thick * 0.95,
                    width: thick * 1.9,
                    height: thick * 1.9,
                    child: const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(color: C.ink, shape: BoxShape.circle))),
                  ),
            ]);
          }),
        ),
      ),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New game'))],
    );
  }
}
