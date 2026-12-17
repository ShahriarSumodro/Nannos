import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/game_checkers.dart';
import '../screens/game_chess.dart';
import '../screens/game_connect4.dart';
import '../screens/game_dots.dart';
import '../screens/game_memory.dart';
import '../screens/game_reversi.dart';
import '../screens/game_rps.dart';
import '../screens/game_simon.dart';
import '../screens/game_tictactoe.dart';
import 'chess_engine.dart';

class GameLevel {
  const GameLevel(this.name, this.blurb, {this.badge});
  final String name, blurb;
  final String? badge; // e.g. "1500" for chess
}

class GameInfo {
  const GameInfo({
    required this.id,
    required this.title,
    required this.tagline,
    required this.icon,
    required this.color,
    required this.category,
    required this.levels,
    required this.rules,
    required this.build,
    this.defaultLevel = 1,
    this.scoreBased = false,
  });
  final String id, title, tagline, category;
  final IconData icon;
  final Color color;
  final List<GameLevel> levels;
  final List<String> rules;
  final Widget Function(int level) build;
  final int defaultLevel;
  final bool scoreBased; // shows a best score instead of wins/losses
}

final games = <GameInfo>[
  GameInfo(
    id: 'chess',
    title: 'Chess',
    tagline: 'From 500 to 2000 rating. Hints, undo, takebacks.',
    icon: Icons.castle_rounded,
    color: C.lilac,
    category: 'Board classics',
    levels: [for (final l in ChessLevel.all) GameLevel(l.name, l.blurb, badge: '${l.elo}')],
    rules: const [
      'You play white and move first. Tap a piece, then a square, or drag it.',
      'Checkmate Nannos\' king to win. Stalemate and repetition are draws.',
      'Stuck? Hint shows a strong move. Undo takes back your last move.',
    ],
    build: (l) => ChessScreen(level: l),
  ),
  GameInfo(
    id: 'checkers',
    title: 'Checkers',
    tagline: 'Jumps, double jumps and kings.',
    icon: Icons.blur_circular_rounded,
    color: C.mint,
    category: 'Board classics',
    levels: const [
      GameLevel('Easy', 'Looks one move ahead and sometimes wanders.'),
      GameLevel('Medium', 'Sees simple traps three moves ahead.'),
      GameLevel('Hard', 'Plans five moves ahead. Watch your back row.'),
      GameLevel('Expert', 'Seven moves deep. Hunts kings and double jumps.'),
    ],
    rules: const [
      'Move diagonally forward. Jump over Nannos\' pieces to capture them.',
      'Captures are mandatory. Pieces that must capture glow.',
      'Reach the far row to become a king that moves both ways.',
    ],
    build: (l) => CheckersScreen(level: l),
  ),
  GameInfo(
    id: 'reversi',
    title: 'Reversi',
    tagline: 'Trap and flip. Corners are gold.',
    icon: Icons.contrast_rounded,
    color: C.mint,
    category: 'Board classics',
    levels: const [
      GameLevel('Easy', 'Grabs whatever flips the most.'),
      GameLevel('Medium', 'Thinks two moves ahead.'),
      GameLevel('Hard', 'Knows corners matter and plans four moves ahead.'),
      GameLevel('Expert', 'Six moves deep and fights for mobility.'),
    ],
    rules: const [
      'Place a disc so Nannos\' discs are trapped in a line between yours. They flip to your colour.',
      'Dots show where you can play. If you can\'t move, you pass.',
      'Most discs when the board is full wins.',
    ],
    build: (l) => ReversiScreen(level: l),
  ),
  GameInfo(
    id: 'connect4',
    title: 'Connect Four',
    tagline: 'Drop discs, line up four.',
    icon: Icons.view_column_rounded,
    color: C.blush,
    category: 'Quick games',
    levels: const [
      GameLevel('Easy', 'Plays almost at random.'),
      GameLevel('Medium', 'Blocks your obvious wins.'),
      GameLevel('Hard', 'Sets up double threats.'),
      GameLevel('Expert', 'Seven moves deep. Very hard to beat.'),
    ],
    rules: const ['Tap a column to drop your disc.', 'Four in a row in any direction wins: across, down or diagonal.'],
    build: (l) => Connect4Screen(level: l),
  ),
  GameInfo(
    id: 'tictactoe',
    title: 'Tic tac toe',
    tagline: 'Quick rounds, up to unbeatable.',
    icon: Icons.grid_3x3_rounded,
    color: C.butter,
    category: 'Quick games',
    levels: const [
      GameLevel('Easy', 'Plays randomly a lot.'),
      GameLevel('Medium', 'Usually spots your threats.'),
      GameLevel('Hard', 'Rarely slips.'),
      GameLevel('Unbeatable', 'Perfect play. A draw is a win!'),
    ],
    rules: const ['Three in a row wins.', 'You take turns starting each round.'],
    build: (l) => TicTacToeScreen(level: l),
  ),
  GameInfo(
    id: 'dots',
    title: 'Dots & Boxes',
    tagline: 'Close boxes, chain combos.',
    icon: Icons.grid_on_rounded,
    color: C.sky,
    category: 'Quick games',
    levels: const [
      GameLevel('Easy', 'Misses free boxes and leaves gifts.'),
      GameLevel('Medium', 'Takes every box and avoids giving any.'),
      GameLevel('Hard', 'When forced, gives away as little as possible.'),
      GameLevel('Expert', 'Counts chains and uses the double-cross trick.'),
    ],
    rules: const [
      'Take turns drawing a line between two dots.',
      'Close a box to claim it and draw again.',
      'Careful: drawing the third side of a box hands it to Nannos.',
    ],
    build: (l) => DotsScreen(level: l),
  ),
  GameInfo(
    id: 'memory',
    title: 'Memory Match',
    tagline: 'Flip cards, find pairs, out-remember Nannos.',
    icon: Icons.style_rounded,
    color: C.coral,
    category: 'Brain & reflex',
    levels: const [
      GameLevel('Easy', '16 cards. Nannos forgets a lot.'),
      GameLevel('Medium', '16 cards. Nannos remembers about half.'),
      GameLevel('Hard', '20 cards. Nannos remembers most of them.'),
      GameLevel('Expert', '24 cards. Nannos never forgets.'),
    ],
    rules: const ['Flip two cards per turn. A match scores and you go again.', 'Nannos watches every card you flip, so remember fast.'],
    build: (l) => MemoryScreen(level: l),
  ),
  GameInfo(
    id: 'rps',
    title: 'Rock Paper Scissors',
    tagline: 'Can Nannos read your patterns?',
    icon: Icons.back_hand_rounded,
    color: C.butter,
    category: 'Brain & reflex',
    levels: const [
      GameLevel('Easy', 'Pure luck.'),
      GameLevel('Medium', 'Counters your favourite throw.'),
      GameLevel('Hard', 'Learns what you throw after each move.'),
      GameLevel('Mind reader', 'Tracks several patterns and picks the one that works on you.'),
    ],
    rules: const ['Rock beats scissors, scissors beat paper, paper beats rock.', 'First to 3 points wins the match. Try not to be predictable!'],
    build: (l) => RpsScreen(level: l),
  ),
  GameInfo(
    id: 'simon',
    title: 'Nannos Says',
    tagline: 'Copy the light-and-sound pattern.',
    icon: Icons.lightbulb_rounded,
    color: C.lilac,
    category: 'Brain & reflex',
    scoreBased: true,
    defaultLevel: 0,
    levels: const [
      GameLevel('Easy', '4 pads, slow pattern.'),
      GameLevel('Medium', '4 pads, faster.'),
      GameLevel('Hard', '6 pads, quick.'),
      GameLevel('Expert', '6 pads, lightning fast.'),
    ],
    rules: const [
      'Nannos lights up a pattern with sounds and faces. Repeat it by tapping the pads.',
      'Each round adds one more step. One mistake ends the run.',
    ],
    build: (l) => SimonScreen(level: l),
  ),
];
