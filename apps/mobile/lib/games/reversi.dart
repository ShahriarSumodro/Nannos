import 'dart:math';

/// Reversi (Othello) on 8×8. 1 = player (moves first), 2 = Nannos.
class Reversi {
  List<int> b = List.filled(64, 0);

  Reversi() {
    b[27] = 2;
    b[28] = 1;
    b[35] = 1;
    b[36] = 2;
  }

  Reversi.copy(Reversi o) : b = [...o.b];

  static const _dirs = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)];

  // Corners are gold, squares next to them are poison.
  static const _weights = [
    120, -20, 20, 5, 5, 20, -20, 120, //
    -20, -40, -5, -5, -5, -5, -40, -20,
    20, -5, 15, 3, 3, 15, -5, 20,
    5, -5, 3, 3, 3, 3, -5, 5,
    5, -5, 3, 3, 3, 3, -5, 5,
    20, -5, 15, 3, 3, 15, -5, 20,
    -20, -40, -5, -5, -5, -5, -40, -20,
    120, -20, 20, 5, 5, 20, -20, 120,
  ];

  /// Discs that playing [sq] for [who] would flip.
  List<int> flips(int sq, int who) {
    if (b[sq] != 0) return const [];
    final out = <int>[];
    final r0 = sq ~/ 8, c0 = sq % 8;
    for (final (dr, dc) in _dirs) {
      final line = <int>[];
      var r = r0 + dr, c = c0 + dc;
      while (r >= 0 && r < 8 && c >= 0 && c < 8 && b[r * 8 + c] == 3 - who) {
        line.add(r * 8 + c);
        r += dr;
        c += dc;
      }
      if (line.isNotEmpty && r >= 0 && r < 8 && c >= 0 && c < 8 && b[r * 8 + c] == who) out.addAll(line);
    }
    return out;
  }

  List<int> moves(int who) => [for (var i = 0; i < 64; i++) if (b[i] == 0 && flips(i, who).isNotEmpty) i];

  /// Plays and returns the flipped discs.
  List<int> play(int sq, int who) {
    final f = flips(sq, who);
    b[sq] = who;
    for (final x in f) {
      b[x] = who;
    }
    return f;
  }

  int count(int who) => b.where((x) => x == who).length;
  bool get over => moves(1).isEmpty && moves(2).isEmpty;
  int? get winner {
    if (!over) return null;
    final a = count(1), n = count(2);
    return a > n ? 1 : (n > a ? 2 : 0);
  }

  int _eval(int who) {
    final empty = b.where((x) => x == 0).length;
    if (empty < 10) return (count(who) - count(3 - who)) * 10;
    var s = 0;
    for (var i = 0; i < 64; i++) {
      if (b[i] == who) s += _weights[i];
      if (b[i] == 3 - who) s -= _weights[i];
    }
    return s + (moves(who).length - moves(3 - who).length) * 6;
  }

  int _negamax(int depth, int alpha, int beta, int who, bool passed) {
    if (depth == 0) return _eval(who);
    final ms = moves(who);
    if (ms.isEmpty) {
      if (passed) {
        final d = count(who) - count(3 - who);
        return d * 1000;
      }
      return -_negamax(depth, -beta, -alpha, 3 - who, true);
    }
    ms.sort((x, y) => _weights[y].compareTo(_weights[x]));
    var best = -1 << 30;
    for (final m in ms) {
      final saved = [...b];
      play(m, who);
      final v = -_negamax(depth - 1, -beta, -alpha, 3 - who, false);
      b = saved;
      if (v > best) best = v;
      if (v > alpha) alpha = v;
      if (alpha >= beta) break;
    }
    return best;
  }

  /// 0 easy (greedy, often random), 1 medium (depth 2), 2 hard (depth 4), 3 expert (depth 6).
  int bestMove(int level) {
    final ms = moves(2)..shuffle();
    final rnd = Random();
    if (level == 0) {
      if (rnd.nextDouble() < 0.45) return ms.first;
      ms.sort((x, y) => flips(y, 2).length.compareTo(flips(x, 2).length));
      return ms.first;
    }
    final depth = [0, 2, 4, 6][level];
    var best = -1 << 30, pick = ms.first;
    for (final m in ms) {
      final saved = [...b];
      play(m, 2);
      final v = -_negamax(depth - 1, -1 << 30, 1 << 30, 1, false) + (level == 1 ? rnd.nextInt(30) : 0);
      b = saved;
      if (v > best) {
        best = v;
        pick = m;
      }
    }
    return pick;
  }

  static bool isCorner(int sq) => sq == 0 || sq == 7 || sq == 56 || sq == 63;
}

/// For `compute`: {'b': board, 'level': 0..3} → square.
int reversiMove(Map<String, Object> args) => (Reversi()..b = [...(args['b'] as List).cast<int>()]).bestMove(args['level'] as int);
