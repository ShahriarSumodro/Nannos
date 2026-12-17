import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/connect4.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class Connect4Screen extends StatefulWidget {
  const Connect4Screen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Expert'];
  @override
  State<Connect4Screen> createState() => _S();
}

class _Fall {
  _Fall(this.col, this.row, this.who, this.id);
  final int col, row, who, id;
}

class _S extends State<Connect4Screen> {
  var g = Connect4();
  final fx = FxController();
  var busy = false;
  var over = false;
  var says = 'You are coral. Drop a disc!';
  var score = [0, 0];
  int? pressedCol;
  _Fall? fall;
  var fallId = 0;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('connect4', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  Duration _fallTime(int row) => Duration(milliseconds: 260 + row * 55);

  Future<void> _animateDrop(int col, int who) async {
    final row = g.drop(col, who)!;
    setState(() => fall = _Fall(col, row, who, ++fallId));
    await Future.delayed(_fallTime(row) + const Duration(milliseconds: 40));
  }

  Future<void> _drop(int col) async {
    if (busy || over) return;
    if (!g.canDrop(col)) {
      Sound.play(Sfx.error, volume: 0.3);
      fx.shake();
      return;
    }
    busy = true;
    HapticFeedback.lightImpact();
    await _animateDrop(col, 1);
    if (!mounted || _end()) return;
    final blocked = g.wasThreat(col);
    if (blocked) fx.flash('Blocked!', color: C.sky);
    hub.game('connect4', blocked ? GameMoment.playerGreatMove : GameMoment.nannosThinking);
    setState(() => says = blocked ? 'Rude! That was my spot.' : 'Thinking…');
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    final m = await Future(() => g.bestMove(widget.level));
    if (!mounted) return;
    // Was Nannos blocking a win of yours?
    final r = g.drop(m, 1);
    final saving = r != null && g.winner() == 1;
    g.undo(m);
    await _animateDrop(m, 2);
    if (!mounted) return;
    busy = false;
    if (_end()) return;
    if (saving) {
      fx.flash('Nope!', color: C.lilac);
      hub.game('connect4', GameMoment.nannosCaptured);
      setState(() => says = 'Saw that coming. Nice try!');
    } else {
      hub.game('connect4', GameMoment.playerTurn);
      setState(() => says = 'Your move.');
    }
  }

  bool _end() {
    final w = g.winner();
    if (w == null && !g.full) return false;
    over = true;
    busy = false;
    final o = w == 1 ? Outcome.win : (w == 2 ? Outcome.lose : Outcome.draw);
    setState(() {
      fall = null;
      if (w == 1) score[0]++;
      if (w == 2) score[1]++;
      says = switch (o) {
        Outcome.win => 'Four in a row?! Okay, you win.',
        Outcome.lose => 'Connect four! I win!',
        Outcome.draw => 'Board full. It\'s a draw!',
      };
    });
    hub.game('connect4', switch (o) { Outcome.win => GameMoment.playerWins, Outcome.lose => GameMoment.nannosWins, Outcome.draw => GameMoment.draw });
    if (o != Outcome.draw) fx.flash('FOUR!', color: o == Outcome.win ? C.coralDeep : C.ink);
    GameStats.record('connect4', widget.level, o);
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : (o == Outcome.lose ? Sfx.lose : Sfx.draw));
      fx.showResult(GameResult(o, o == Outcome.win ? 'You win!' : (o == Outcome.lose ? 'Nannos wins' : 'Draw'), 'You ${score[0]} · Nannos ${score[1]}'));
    });
    return true;
  }

  void _reset() {
    fx.clearResult();
    setState(() {
      g = Connect4();
      over = false;
      busy = false;
      fall = null;
      says = 'Fresh board. You start!';
    });
    Sound.play(Sfx.pop);
    hub.game('connect4', GameMoment.start);
  }

  @override
  Widget build(BuildContext context) {
    final win = g.winCells() ?? const <(int, int)>[];
    return GameScaffold(
      title: 'Connect Four',
      says: says,
      levelName: Connect4Screen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      header: ScoreLine(you: score[0], nannos: score[1], yourTurn: over ? null : !busy),
      board: AspectRatio(
        aspectRatio: 7 / 6.6,
        child: LayoutBuilder(builder: (context, box) {
          final pad = 8.0;
          final cw = (box.maxWidth - pad * 2) / Connect4.cols;
          final top = cw * 0.6;
          final ch = (box.maxHeight - top - pad * 2) / Connect4.rows;
          final d = (cw < ch ? cw : ch) * 0.82;
          Offset cellPos(int r, int c) => Offset(pad + c * cw + (cw - d) / 2, top + pad + r * ch + (ch - d) / 2);
          Widget disc(int who, {double opacity = 1}) => Opacity(
                opacity: opacity,
                child: Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: who == 1 ? C.coral : C.butter,
                    border: Border.all(color: C.ink.withValues(alpha: 0.25), width: 2),
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.4),
                      colors: who == 1 ? [const Color(0xFFFF9C83), C.coral] : [const Color(0xFFFFEAA8), C.butter],
                    ),
                  ),
                ),
              );
          return Stack(clipBehavior: Clip.none, children: [
            // Ghost disc above the pressed column.
            if (pressedCol != null && !busy && !over)
              Positioned(left: pad + pressedCol! * cw + (cw - d) / 2, top: 0, child: disc(1, opacity: 0.55)),
            Positioned(
              left: 0,
              right: 0,
              top: top,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.all(pad),
                decoration: BoxDecoration(
                  color: const Color(0xFF3F6FB5),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: C.ink, width: 2.5),
                  boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
                ),
                child: Row(children: [
                  for (var c = 0; c < Connect4.cols; c++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'Column ${c + 1}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (_) => setState(() => pressedCol = c),
                          onTapCancel: () => setState(() => pressedCol = null),
                          onTapUp: (_) {
                            setState(() => pressedCol = null);
                            _drop(c);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: pressedCol == c ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(children: [
                              for (var r = 0; r < Connect4.rows; r++)
                                Expanded(
                                  child: Center(
                                    child: Stack(alignment: Alignment.center, children: [
                                      Container(width: d, height: d, decoration: const BoxDecoration(color: C.cream, shape: BoxShape.circle)),
                                      if (g.g[r][c] != 0 && !(fall != null && fall!.col == c && fall!.row == r)) disc(g.g[r][c]),
                                      if (win.contains((r, c))) SizedBox(width: d * 1.3, height: d * 1.3, child: const Pulse(color: Colors.white, radius: 99)),
                                      if (win.contains((r, c))) Icon(Icons.star_rounded, color: C.ink.withValues(alpha: 0.75), size: d * 0.5),
                                    ]),
                                  ),
                                ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
            // The falling disc, drawn over the frame. It stays at its landing spot until the next drop.
            if (fall != null)
              IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(fall!.id),
                  tween: Tween(begin: -1.15, end: fall!.row.toDouble()),
                  duration: _fallTime(fall!.row),
                  curve: Curves.bounceOut,
                  onEnd: () {
                    Sound.play(Sfx.move);
                    HapticFeedback.selectionClick();
                  },
                  builder: (_, r, child) => Stack(children: [Positioned(left: cellPos(0, fall!.col).dx, top: cellPos(0, 0).dy + r * ch, child: child!)]),
                  child: disc(fall!.who),
                ),
              ),
          ]);
        }),
      ),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New game'))],
    );
  }
}
