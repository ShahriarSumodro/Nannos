import 'dart:math';

/// Connect Four, 7 columns × 6 rows. 1 = player (red), 2 = Nannos (yellow).
class Connect4 {
  static const cols = 7, rows = 6;
  List<List<int>> g = List.generate(rows, (_) => List.filled(cols, 0)); // g[row][col], row 0 = top

  int? drop(int col, int who) {
    for (var r = rows - 1; r >= 0; r--) {
      if (g[r][col] == 0) {
        g[r][col] = who;
        return r;
      }
    }
    return null;
  }

  void undo(int col) {
    for (var r = 0; r < rows; r++) {
      if (g[r][col] != 0) {
        g[r][col] = 0;
        return;
      }
    }
  }

  bool canDrop(int col) => g[0][col] == 0;
  List<int> get validCols => [for (var c = 0; c < cols; c++) if (canDrop(c)) c];
  bool get full => validCols.isEmpty;

  /// Returns the winning cells or null.
  List<(int, int)>? winCells() {
    const dirs = [(0, 1), (1, 0), (1, 1), (1, -1)];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final w = g[r][c];
        if (w == 0) continue;
        for (final (dr, dc) in dirs) {
          final cells = <(int, int)>[];
          for (var k = 0; k < 4; k++) {
            final rr = r + dr * k, cc = c + dc * k;
            if (rr < 0 || rr >= rows || cc < 0 || cc >= cols || g[rr][cc] != w) break;
            cells.add((rr, cc));
          }
          if (cells.length == 4) return cells;
        }
      }
    }
    return null;
  }

  int? winner() {
    final w = winCells();
    return w == null ? null : g[w.first.$1][w.first.$2];
  }

  int _scoreWindow(List<int> w) {
    final mine = w.where((x) => x == 2).length, theirs = w.where((x) => x == 1).length, empty = w.where((x) => x == 0).length;
    if (mine == 4) return 1000;
    if (mine == 3 && empty == 1) return 6;
    if (mine == 2 && empty == 2) return 2;
    if (theirs == 3 && empty == 1) return -8;
    if (theirs == 2 && empty == 2) return -1;
    return 0;
  }

  int evaluate() {
    var s = 0;
    for (var r = 0; r < rows; r++) {
      if (g[r][3] == 2) s += 3;
      if (g[r][3] == 1) s -= 3;
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (c + 3 < cols) s += _scoreWindow([for (var k = 0; k < 4; k++) g[r][c + k]]);
        if (r + 3 < rows) s += _scoreWindow([for (var k = 0; k < 4; k++) g[r + k][c]]);
        if (r + 3 < rows && c + 3 < cols) s += _scoreWindow([for (var k = 0; k < 4; k++) g[r + k][c + k]]);
        if (r + 3 < rows && c - 3 >= 0) s += _scoreWindow([for (var k = 0; k < 4; k++) g[r + k][c - k]]);
      }
    }
    return s;
  }

  int _ab(int depth, int a, int b, bool maxing) {
    final w = winner();
    if (w == 2) return 100000 + depth;
    if (w == 1) return -100000 - depth;
    if (depth == 0 || full) return evaluate();
    final order = validCols..sort((x, y) => (x - 3).abs().compareTo((y - 3).abs()));
    if (maxing) {
      var v = -1 << 30;
      for (final c in order) {
        drop(c, 2);
        v = max(v, _ab(depth - 1, a, b, false));
        undo(c);
        a = max(a, v);
        if (a >= b) break;
      }
      return v;
    } else {
      var v = 1 << 30;
      for (final c in order) {
        drop(c, 1);
        v = min(v, _ab(depth - 1, a, b, true));
        undo(c);
        b = min(b, v);
        if (a >= b) break;
      }
      return v;
    }
  }

  /// level 0..3 → search depth 1, 3, 5, 7.
  int bestMove(int level) {
    final depth = [1, 3, 5, 7][level];
    final rnd = Random();
    if (level == 0 && rnd.nextDouble() < 0.3) return validCols[rnd.nextInt(validCols.length)];
    var best = -1 << 30;
    var move = validCols.first;
    for (final c in [...validCols]..shuffle(rnd)) {
      drop(c, 2);
      final v = _ab(depth - 1, -1 << 30, 1 << 30, false);
      undo(c);
      if (v > best) {
        best = v;
        move = c;
      }
    }
    return move;
  }

  /// True if Nannos could have won by playing in [col] (i.e. the player just blocked it).
  bool wasThreat(int col) {
    undo(col);
    final r = drop(col, 2);
    final threat = r != null && winner() == 2;
    undo(col);
    drop(col, 1);
    return threat;
  }
}
