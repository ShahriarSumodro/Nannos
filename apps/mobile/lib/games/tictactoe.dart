import 'dart:math';

/// Tic tac toe. Player is 'X', Nannos is 'O'.
class TicTacToe {
  List<String?> cells = List.filled(9, null);
  static const lines = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6],
  ];

  String? winner([List<String?>? b]) {
    final c = b ?? cells;
    for (final l in lines) {
      if (c[l[0]] != null && c[l[0]] == c[l[1]] && c[l[1]] == c[l[2]]) return c[l[0]];
    }
    return null;
  }

  List<int>? winningLine() {
    for (final l in lines) {
      if (cells[l[0]] != null && cells[l[0]] == cells[l[1]] && cells[l[1]] == cells[l[2]]) return l;
    }
    return null;
  }

  bool get full => cells.every((c) => c != null);
  bool get over => winner() != null || full;

  /// 0 easy, 1 medium, 2 hard, 3 unbeatable.
  int bestMove(int level) {
    final free = [for (var i = 0; i < 9; i++) if (cells[i] == null) i];
    final rnd = Random();
    final randomChance = [0.65, 0.35, 0.12, 0.0][level];
    if (rnd.nextDouble() < randomChance) return free[rnd.nextInt(free.length)];
    var best = -1000, move = free.first;
    for (final i in free) {
      cells[i] = 'O';
      final s = _minimax(false, 0);
      cells[i] = null;
      if (s > best) {
        best = s;
        move = i;
      }
    }
    return move;
  }

  int _minimax(bool nannosTurn, int depth) {
    final w = winner();
    if (w == 'O') return 10 - depth;
    if (w == 'X') return depth - 10;
    if (full) return 0;
    var best = nannosTurn ? -1000 : 1000;
    for (var i = 0; i < 9; i++) {
      if (cells[i] != null) continue;
      cells[i] = nannosTurn ? 'O' : 'X';
      final s = _minimax(!nannosTurn, depth + 1);
      cells[i] = null;
      best = nannosTurn ? max(best, s) : min(best, s);
    }
    return best;
  }

  /// Would the player have won next turn if they hadn't blocked? Used for "great move" reactions.
  bool blocksWin(int i) {
    final saved = cells[i];
    cells[i] = 'O';
    final w = winner() == 'O';
    cells[i] = saved;
    return w;
  }
}
