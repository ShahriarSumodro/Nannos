import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/tictactoe.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class TicTacToeScreen extends StatefulWidget {
  const TicTacToeScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Unbeatable'];
  @override
  State<TicTacToeScreen> createState() => _S();
}

class _S extends State<TicTacToeScreen> {
  var g = TicTacToe();
  final fx = FxController();
  var says = 'You are X. Your move!';
  var busy = false;
  var score = [0, 0, 0]; // you, nannos, draws
  var round = 1;
  var youStart = true;
  int? lastCell;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('tictactoe', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  Future<void> _tap(int i) async {
    if (busy || g.over) return;
    if (g.cells[i] != null) {
      Sound.play(Sfx.error, volume: 0.3);
      fx.shake();
      return;
    }
    HapticFeedback.selectionClick();
    Sound.play(Sfx.pop);
    final blocked = g.blocksWin(i);
    setState(() {
      g.cells[i] = 'X';
      lastCell = i;
    });
    if (_end()) return;
    if (blocked) {
      hub.game('tictactoe', GameMoment.playerGreatMove);
      fx.flash('Blocked!', color: C.sky);
      setState(() => says = 'Hey! You blocked me.');
    } else {
      hub.game('tictactoe', GameMoment.nannosThinking);
      setState(() => says = 'Hmm, let me think…');
    }
    await _nannos();
  }

  Future<void> _nannos() async {
    busy = true;
    await Future.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;
    final m = g.bestMove(widget.level);
    Sound.play(Sfx.tap);
    HapticFeedback.lightImpact();
    setState(() {
      g.cells[m] = 'O';
      lastCell = m;
    });
    busy = false;
    if (_end()) return;
    hub.game('tictactoe', GameMoment.playerTurn);
    setState(() => says = 'Your turn. I\'m watching…');
  }

  bool _end() {
    final w = g.winner();
    if (w == null && !g.full) return false;
    busy = true;
    var o = Outcome.draw;
    setState(() {
      if (w == 'X') {
        score[0]++;
        says = 'You win… rematch?';
        hub.game('tictactoe', GameMoment.playerWins);
        o = Outcome.win;
      } else if (w == 'O') {
        score[1]++;
        says = 'Three in a row! I win!';
        hub.game('tictactoe', GameMoment.nannosWins);
        o = Outcome.lose;
      } else {
        score[2]++;
        says = 'A draw. Nobody cries today.';
        hub.game('tictactoe', GameMoment.draw);
        o = Outcome.draw;
      }
    });
    GameStats.record('tictactoe', widget.level, o);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : (o == Outcome.lose ? Sfx.lose : Sfx.draw));
      fx.showResult(GameResult(
        o,
        o == Outcome.win ? 'You win!' : (o == Outcome.lose ? 'Nannos wins' : 'Draw'),
        'Round $round · You ${score[0]} · Nannos ${score[1]} · Draws ${score[2]}',
      ));
    });
    return true;
  }

  void _reset() {
    fx.clearResult();
    youStart = !youStart;
    setState(() {
      g = TicTacToe();
      round++;
      lastCell = null;
      busy = false;
      says = youStart ? 'Round $round. You go first!' : 'Round $round. My turn first!';
    });
    Sound.play(Sfx.pop);
    hub.game('tictactoe', GameMoment.start);
    if (!youStart) _nannos();
  }

  @override
  Widget build(BuildContext context) {
    final win = g.winningLine();
    return GameScaffold(
      title: 'Tic tac toe',
      says: says,
      levelName: TicTacToeScreen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      maxBoardWidth: 420,
      header: ScoreLine(you: score[0], nannos: score[1], yourTurn: g.over ? null : !busy),
      board: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(builder: (context, box) {
          final s = box.maxWidth;
          return Stack(children: [
            GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < 9; i++)
                  Semantics(
                    button: true,
                    label: 'Cell ${i + 1}, ${g.cells[i] ?? 'empty'}',
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      decoration: BoxDecoration(
                        color: win != null && win.contains(i) ? C.butter : C.paper,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: i == lastCell ? C.ink : C.line, width: i == lastCell ? 2 : 1),
                        boxShadow: [BoxShadow(color: C.ink.withValues(alpha: 0.12), offset: const Offset(0, 4))],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => _tap(i),
                          child: Center(
                            child: g.cells[i] == null
                                ? const SizedBox()
                                : TweenAnimationBuilder<double>(
                                    key: ValueKey('$round-$i'),
                                    tween: Tween(begin: 0, end: 1),
                                    duration: const Duration(milliseconds: 380),
                                    curve: Curves.easeOutBack,
                                    builder: (_, t, child) => Transform.rotate(angle: (1 - t) * -0.8, child: Transform.scale(scale: t, child: child)),
                                    child: g.cells[i] == 'X'
                                        ? Icon(Icons.close_rounded, size: s * 0.2, color: C.coralDeep)
                                        : Icon(Icons.circle_outlined, size: s * 0.17, color: C.ink),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (win != null)
              IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('line$round'),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, __) => CustomPaint(size: Size.infinite, painter: _WinLine(win, t, g.winner() == 'X' ? C.coralDeep : C.ink)),
                ),
              ),
          ]);
        }),
      ),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New round'))],
    );
  }
}

class _WinLine extends CustomPainter {
  _WinLine(this.cells, this.t, this.color);
  final List<int> cells;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = (size.width + 10) / 3;
    Offset center(int i) => Offset((i % 3) * cell + (cell - 10) / 2, (i ~/ 3) * cell + (cell - 10) / 2);
    final a = center(cells.first), b = center(cells.last);
    final dir = b - a;
    final start = a - dir * 0.18;
    final end = start + (dir * 1.36) * t;
    canvas.drawLine(start, end, Paint()
      ..color = color
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_WinLine old) => old.t != t;
}
