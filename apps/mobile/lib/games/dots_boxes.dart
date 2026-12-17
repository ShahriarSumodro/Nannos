import 'dart:math';

/// Dots and Boxes on a 4×4 box grid (5×5 dots). 1 = player, 2 = Nannos.
/// Edges 0..19 are horizontal (row r 0..4, col c 0..3 → r*4+c),
/// edges 20..39 are vertical (row r 0..3, col c 0..4 → 20 + r*5+c).
/// Completing a box scores it and gives the same player another turn.
class DotsBoxes {
  static const n = 4;
  static const edgeCount = 40;
  List<int> edges = List.filled(edgeCount, 0); // 0 free, else who drew it
  List<int> boxes = List.filled(n * n, 0); // 0 open, else owner

  DotsBoxes();
  DotsBoxes.copy(DotsBoxes o)
      : edges = [...o.edges],
        boxes = [...o.boxes];

  static int h(int r, int c) => r * n + c;
  static int v(int r, int c) => 20 + r * (n + 1) + c;
  static List<int> boxEdges(int bx) {
    final r = bx ~/ n, c = bx % n;
    return [h(r, c), h(r + 1, c), v(r, c), v(r, c + 1)];
  }

  /// Boxes that touch an edge (one or two).
  static List<int> boxesOf(int e) {
    if (e < 20) {
      final r = e ~/ n, c = e % n;
      return [if (r > 0) (r - 1) * n + c, if (r < n) r * n + c];
    }
    final x = e - 20, r = x ~/ (n + 1), c = x % (n + 1);
    return [if (c > 0) r * n + c - 1, if (c < n) r * n + c];
  }

  int sides(int bx) => boxEdges(bx).where((e) => edges[e] != 0).length;
  List<int> get free => [for (var e = 0; e < edgeCount; e++) if (edges[e] == 0) e];
  bool get over => !edges.contains(0);
  int score(int who) => boxes.where((x) => x == who).length;

  /// Draws [e] for [who]; returns the boxes it completed (empty = turn passes).
  List<int> play(int e, int who) {
    edges[e] = who;
    final done = <int>[];
    for (final bx in boxesOf(e)) {
      if (boxes[bx] == 0 && sides(bx) == 4) {
        boxes[bx] = who;
        done.add(bx);
      }
    }
    return done;
  }

  bool _completes(int e) => boxesOf(e).any((bx) => boxes[bx] == 0 && sides(bx) == 3);
  bool _safe(int e) => boxesOf(e).every((bx) => sides(bx) < 2);

  /// How many boxes the opponent would grab greedily if we played [e] and passed the turn.
  int _giveaway(int e) {
    final s = DotsBoxes.copy(this);
    s.edges[e] = 9;
    var taken = 0;
    var again = true;
    while (again) {
      again = false;
      for (final x in s.free) {
        if (s._completes(x)) {
          taken += s.play(x, 9).length;
          again = true;
          break;
        }
      }
    }
    return taken;
  }

  /// The "Hard" policy: take boxes, otherwise play safe, otherwise give away as little as possible.
  int _policy(int who, Random rnd, {bool greedy = true}) {
    final f = free;
    if (greedy) {
      for (final e in f) {
        if (_completes(e)) return e;
      }
    }
    final safe = f.where(_safe).toList();
    if (safe.isNotEmpty) return safe[rnd.nextInt(safe.length)];
    var best = f.first, least = 1 << 20;
    for (final e in f) {
      final g = _giveaway(e);
      if (g < least) {
        least = g;
        best = e;
      }
    }
    return best;
  }

  int _rollout(int who, int e, Random rnd) {
    final s = DotsBoxes.copy(this);
    var turn = s.play(e, who).isEmpty ? 3 - who : who;
    var guard = 0;
    while (!s.over && guard++ < 60) {
      final m = s._policy(turn, rnd);
      if (s.play(m, turn).isEmpty) turn = 3 - turn;
    }
    return s.score(who) - s.score(3 - who);
  }

  /// 0 easy, 1 medium, 2 hard, 3 expert.
  int bestMove(int level) {
    final rnd = Random();
    final f = free;
    switch (level) {
      case 0:
        if (rnd.nextDouble() < 0.6) {
          for (final e in f) {
            if (_completes(e)) return e;
          }
        }
        return f[rnd.nextInt(f.length)];
      case 1:
        for (final e in f) {
          if (_completes(e)) return e;
        }
        final safe = f.where(_safe).toList();
        return safe.isNotEmpty ? safe[rnd.nextInt(safe.length)] : f[rnd.nextInt(f.length)];
      case 2:
        return _policy(2, rnd);
      default:
        // Expert: while safe moves remain play the hard policy; in the endgame,
        // try every move (including declining boxes, i.e. double-dealing) and roll out.
        if (f.any(_safe)) return _policy(2, rnd);
        var best = f.first, bestV = -1 << 20;
        for (final e in f) {
          var v = 0;
          for (var k = 0; k < 3; k++) {
            v += _rollout(2, e, rnd);
          }
          if (v > bestV) {
            bestV = v;
            best = e;
          }
        }
        return best;
    }
  }
}
