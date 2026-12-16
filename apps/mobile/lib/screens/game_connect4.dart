import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/connect4.dart';
import '../services/device_hub.dart';
import '../widgets/buddy_bar.dart';

class Connect4Screen extends StatefulWidget {
  const Connect4Screen({super.key});
  @override
  State<Connect4Screen> createState() => _S();
}

class _S extends State<Connect4Screen> {
  var g = Connect4();
  var level = 1;
  var busy = false;
  var says = 'You are red. Drop a disc!';
  var over = false;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('connect4', GameMoment.start));
  }

  Future<void> _drop(int col) async {
    if (busy || over || !g.canDrop(col)) return;
    HapticFeedback.lightImpact();
    setState(() => g.drop(col, 1));
    if (_end()) return;
    final blocked = g.wasThreat(col);
    hub.game('connect4', blocked ? GameMoment.playerGreatMove : GameMoment.nannosThinking);
    setState(() => says = blocked ? 'Rude! That was my spot.' : 'Thinking…');
    busy = true;
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final m = await Future(() => g.bestMove(level));
    if (!mounted) return;
    setState(() => g.drop(m, 2));
    busy = false;
    if (_end()) return;
    hub.game('connect4', GameMoment.playerTurn);
    setState(() => says = 'Your move.');
  }

  bool _end() {
    final w = g.winner();
    if (w == null && !g.full) return false;
    over = true;
    setState(() {
      if (w == 1) {
        says = 'Four in a row?! Okay, you win.';
        hub.game('connect4', GameMoment.playerWins);
      } else if (w == 2) {
        says = 'Connect four! I win!';
        hub.game('connect4', GameMoment.nannosWins);
      } else {
        says = 'Board full. It\'s a draw!';
        hub.game('connect4', GameMoment.draw);
      }
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final win = g.winCells() ?? const [];
    return GameScaffold(
      title: 'Connect Four',
      says: says,
      levels: const ['Easy', 'Medium', 'Hard'],
      level: level,
      onLevel: (l) => setState(() => level = l),
      board: AspectRatio(
        aspectRatio: 7 / 6,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: const Color(0xFF3F6FB5), borderRadius: BorderRadius.circular(24)),
          child: Row(
            children: [
              for (var c = 0; c < Connect4.cols; c++)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Column ${c + 1}',
                    child: GestureDetector(
                      onTap: () => _drop(c),
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        children: [
                          for (var r = 0; r < Connect4.rows; r++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: [C.cream, C.coral, C.butter][g.g[r][c]],
                                    border: win.contains((r, c)) ? Border.all(color: C.ink, width: 3) : null,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      controls: [
        FilledButton.icon(
          onPressed: () {
            setState(() {
              g = Connect4();
              over = false;
              busy = false;
              says = 'Fresh board. You start!';
            });
            hub.game('connect4', GameMoment.start);
          },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('New game'),
        ),
      ],
    );
  }
}
