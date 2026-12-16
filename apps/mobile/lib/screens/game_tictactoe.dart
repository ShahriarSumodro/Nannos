import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/tictactoe.dart';
import '../services/device_hub.dart';
import '../widgets/buddy_bar.dart';

class TicTacToeScreen extends StatefulWidget {
  const TicTacToeScreen({super.key});
  @override
  State<TicTacToeScreen> createState() => _S();
}

class _S extends State<TicTacToeScreen> {
  var g = TicTacToe();
  var level = 1;
  var says = 'You are X. Your move!';
  var busy = false;
  var score = [0, 0, 0]; // you, nannos, draws
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('tictactoe', GameMoment.start));
  }

  Future<void> _tap(int i) async {
    if (busy || g.cells[i] != null || g.over) return;
    HapticFeedback.selectionClick();
    final blocked = g.blocksWin(i);
    setState(() => g.cells[i] = 'X');
    if (_end()) return;
    if (blocked) {
      hub.game('tictactoe', GameMoment.playerGreatMove);
      setState(() => says = 'Hey! You blocked me.');
    } else {
      hub.game('tictactoe', GameMoment.nannosThinking);
      setState(() => says = 'Hmm, let me think…');
    }
    busy = true;
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final m = g.bestMove(level);
    setState(() => g.cells[m] = 'O');
    busy = false;
    if (_end()) return;
    hub.game('tictactoe', GameMoment.playerTurn);
    setState(() => says = 'Your turn. I\'m watching…');
  }

  bool _end() {
    final w = g.winner();
    if (w == null && !g.full) return false;
    setState(() {
      if (w == 'X') {
        score[0]++;
        says = 'You win… rematch?';
        hub.game('tictactoe', GameMoment.playerWins);
      } else if (w == 'O') {
        score[1]++;
        says = 'I win! Better luck next time.';
        hub.game('tictactoe', GameMoment.nannosWins);
      } else {
        score[2]++;
        says = 'A draw. Nobody cries today.';
        hub.game('tictactoe', GameMoment.draw);
      }
    });
    return true;
  }

  void _reset() {
    setState(() {
      g = TicTacToe();
      says = 'New round. You go first!';
      busy = false;
    });
    hub.game('tictactoe', GameMoment.start);
  }

  @override
  Widget build(BuildContext context) {
    final win = g.winningLine() ?? const [];
    return GameScaffold(
      title: 'Tic tac toe',
      says: says,
      levels: const ['Easy', 'Medium', 'Unbeatable'],
      level: level,
      onLevel: (l) => setState(() => level = l),
      board: Column(children: [
        Text('You ${score[0]}  ·  Nannos ${score[1]}  ·  Draws ${score[2]}', style: const TextStyle(fontWeight: FontWeight.w700, color: C.muted)),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 1,
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < 9; i++)
                Semantics(
                  button: true,
                  label: 'Cell ${i + 1}, ${g.cells[i] ?? 'empty'}',
                  child: Material(
                    color: win.contains(i) ? C.butter : C.paper,
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => _tap(i),
                      child: Center(
                        child: AnimatedScale(
                          scale: g.cells[i] == null ? 0 : 1,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          child: g.cells[i] == 'X'
                              ? const Icon(Icons.close_rounded, size: 64, color: C.coralDeep)
                              : const Icon(Icons.circle_outlined, size: 56, color: C.ink),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ]),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New round'))],
    );
  }
}
