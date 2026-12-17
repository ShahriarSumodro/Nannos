import 'dart:math';

/// English draughts on an 8×8 board. Player = 1 (moves up), Nannos = 2 (moves down).
/// Pieces: 0 empty, 1/2 men, 3/4 kings (3 = player king, 4 = Nannos king).
class CheckersMove {
  CheckersMove(this.path, this.captured);
  final List<int> path; // squares visited, index = row*8+col
  final List<int> captured;
  int get from => path.first;
  int get to => path.last;
}

class Checkers {
  List<int> b = List.filled(64, 0);

  Checkers() {
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if ((r + c).isOdd) {
          if (r < 3) b[r * 8 + c] = 2;
          if (r > 4) b[r * 8 + c] = 1;
        }
      }
    }
  }

  Checkers.copy(Checkers o) : b = [...o.b];

  static int owner(int p) => p == 0 ? 0 : (p == 1 || p == 3 ? 1 : 2);
  static bool isKing(int p) => p >= 3;

  List<(int, int)> _dirs(int p) {
    if (isKing(p)) return const [(-1, -1), (-1, 1), (1, -1), (1, 1)];
    return owner(p) == 1 ? const [(-1, -1), (-1, 1)] : const [(1, -1), (1, 1)];
  }

  void _jumps(int sq, int piece, List<int> path, List<int> caps, List<CheckersMove> out) {
    final r = sq ~/ 8, c = sq % 8;
    var extended = false;
    for (final (dr, dc) in _dirs(piece)) {
      final mr = r + dr, mc = c + dc, tr = r + 2 * dr, tc = c + 2 * dc;
      if (tr < 0 || tr > 7 || tc < 0 || tc > 7) continue;
      final mid = mr * 8 + mc, to = tr * 8 + tc;
      if (owner(b[mid]) == 0 || owner(b[mid]) == owner(piece) || caps.contains(mid)) continue;
      if (b[to] != 0 && to != path.first) continue;
      extended = true;
      // A man reaching the far row is crowned and the move ends.
      final crowned = !isKing(piece) && ((owner(piece) == 1 && tr == 0) || (owner(piece) == 2 && tr == 7));
      if (crowned) {
        out.add(CheckersMove([...path, to], [...caps, mid]));
      } else {
        _jumps(to, piece, [...path, to], [...caps, mid], out);
      }
    }
    if (!extended && caps.isNotEmpty) out.add(CheckersMove(path, caps));
  }

  /// Legal moves for [who]. Captures are mandatory.
  List<CheckersMove> moves(int who) {
    final jumps = <CheckersMove>[];
    final steps = <CheckersMove>[];
    for (var sq = 0; sq < 64; sq++) {
      final p = b[sq];
      if (owner(p) != who) continue;
      _jumps(sq, p, [sq], [], jumps);
      final r = sq ~/ 8, c = sq % 8;
      for (final (dr, dc) in _dirs(p)) {
        final tr = r + dr, tc = c + dc;
        if (tr < 0 || tr > 7 || tc < 0 || tc > 7) continue;
        if (b[tr * 8 + tc] == 0) steps.add(CheckersMove([sq, tr * 8 + tc], []));
      }
    }
    return jumps.isNotEmpty ? jumps : steps;
  }

  /// Apply a move. Returns true if a man was crowned.
  bool apply(CheckersMove m) {
    var p = b[m.from];
    b[m.from] = 0;
    for (final c in m.captured) {
      b[c] = 0;
    }
    final row = m.to ~/ 8;
    var crowned = false;
    if (p == 1 && row == 0) {
      p = 3;
      crowned = true;
    } else if (p == 2 && row == 7) {
      p = 4;
      crowned = true;
    }
    b[m.to] = p;
    return crowned;
  }

  int? winner(int toMove) {
    if (moves(toMove).isEmpty) return toMove == 1 ? 2 : 1;
    return null;
  }

  int evaluate() {
    var s = 0;
    for (var sq = 0; sq < 64; sq++) {
      final p = b[sq];
      if (p == 0) continue;
      final r = sq ~/ 8;
      final v = isKing(p) ? 175 : 100 + (owner(p) == 2 ? r * 4 : (7 - r) * 4);
      s += owner(p) == 2 ? v : -v;
    }
    return s;
  }

  int _ab(int depth, int a, int bb, int who) {
    final ms = moves(who);
    if (ms.isEmpty) return who == 2 ? -100000 - depth : 100000 + depth;
    if (depth == 0) return evaluate();
    if (who == 2) {
      var v = -1 << 30;
      for (final m in ms) {
        final saved = [...b];
        apply(m);
        v = max(v, _ab(depth - 1, a, bb, 1));
        b = saved;
        a = max(a, v);
        if (a >= bb) break;
      }
      return v;
    } else {
      var v = 1 << 30;
      for (final m in ms) {
        final saved = [...b];
        apply(m);
        v = min(v, _ab(depth - 1, a, bb, 2));
        b = saved;
        bb = min(bb, v);
        if (a >= bb) break;
      }
      return v;
    }
  }

  /// level 0..3 → depth 1, 3, 5, 7.
  CheckersMove bestMove(int level) {
    final ms = moves(2)..shuffle(Random());
    if (level == 0 && Random().nextDouble() < 0.3) return ms.first;
    final depth = [1, 3, 5, 7][level];
    var best = -1 << 30;
    var pick = ms.first;
    for (final m in ms) {
      final saved = [...b];
      apply(m);
      final v = _ab(depth - 1, -1 << 30, 1 << 30, 1);
      b = saved;
      if (v > best) {
        best = v;
        pick = m;
      }
    }
    return pick;
  }
}
