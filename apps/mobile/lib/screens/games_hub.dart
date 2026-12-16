import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'game_checkers.dart';
import 'game_chess.dart';
import 'game_connect4.dart';
import 'game_tictactoe.dart';

class GamesHub extends StatelessWidget {
  const GamesHub({super.key});

  @override
  Widget build(BuildContext context) {
    final games = <(String, String, IconData, Color, Widget Function())>[
      ('Chess', '5 levels · the classic', Icons.castle_rounded, C.lilac, () => const ChessScreen()),
      ('Checkers', 'Jumps, kings & mandatory captures', Icons.blur_circular_rounded, C.mint, () => const CheckersScreen()),
      ('Tic tac toe', 'Quick rounds · up to unbeatable', Icons.grid_3x3_rounded, C.butter, () => const TicTacToeScreen()),
      ('Connect Four', 'Drop discs, line up four', Icons.view_column_rounded, C.blush, () => const Connect4Screen()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Games')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: games.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == 0) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text('Nannos watches your screen and reacts to every move. No Nannos? You can still play.', style: TextStyle(color: C.muted, fontSize: 15)),
            );
          }
          final (title, sub, icon, color, page) = games[i - 1];
          return Panel(
            color: color,
            padding: const EdgeInsets.all(20),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())),
            child: Row(children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: C.paper.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(18)),
                child: Icon(icon, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: display(22, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(color: C.ink.withValues(alpha: 0.7))),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          );
        },
      ),
    );
  }
}
