import 'dart:math';
import 'package:chess/chess.dart' as ch;

/// Simple alpha-beta chess engine on top of the `chess` package (rules only).
/// Runs in a background isolate on phones via `compute`.

const _value = {'p': 100, 'n': 320, 'b': 330, 'r': 500, 'q': 900, 'k': 0};

// Piece-square tables from white's point of view, a8..h1 (rank 8 first).
const _pst = {
  'p': [0, 0, 0, 0, 0, 0, 0, 0, 50, 50, 50, 50, 50, 50, 50, 50, 10, 10, 20, 30, 30, 20, 10, 10, 5, 5, 10, 25, 25, 10, 5, 5, 0, 0, 0, 20, 20, 0, 0, 0, 5, -5, -10, 0, 0, -10, -5, 5, 5, 10, 10, -20, -20, 10, 10, 5, 0, 0, 0, 0, 0, 0, 0, 0],
  'n': [-50, -40, -30, -30, -30, -30, -40, -50, -40, -20, 0, 0, 0, 0, -20, -40, -30, 0, 10, 15, 15, 10, 0, -30, -30, 5, 15, 20, 20, 15, 5, -30, -30, 0, 15, 20, 20, 15, 0, -30, -30, 5, 10, 15, 15, 10, 5, -30, -40, -20, 0, 5, 5, 0, -20, -40, -50, -40, -30, -30, -30, -30, -40, -50],
  'b': [-20, -10, -10, -10, -10, -10, -10, -20, -10, 0, 0, 0, 0, 0, 0, -10, -10, 0, 5, 10, 10, 5, 0, -10, -10, 5, 5, 10, 10, 5, 5, -10, -10, 0, 10, 10, 10, 10, 0, -10, -10, 10, 10, 10, 10, 10, 10, -10, -10, 5, 0, 0, 0, 0, 5, -10, -20, -10, -10, -10, -10, -10, -10, -20],
  'r': [0, 0, 0, 0, 0, 0, 0, 0, 5, 10, 10, 10, 10, 10, 10, 5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, 0, 0, 0, 5, 5, 0, 0, 0],
  'q': [-20, -10, -10, -5, -5, -10, -10, -20, -10, 0, 0, 0, 0, 0, 0, -10, -10, 0, 5, 5, 5, 5, 0, -10, -5, 0, 5, 5, 5, 5, 0, -5, 0, 0, 5, 5, 5, 5, 0, -5, -10, 5, 5, 5, 5, 5, 0, -10, -10, 0, 5, 0, 0, 0, 0, -10, -20, -10, -10, -5, -5, -10, -10, -20],
  'k': [-30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -20, -30, -30, -40, -40, -30, -30, -20, -10, -20, -20, -20, -20, -20, -20, -10, 20, 20, 0, 0, 0, 0, 20, 20, 20, 30, 10, 0, 0, 10, 30, 20],
};

/// Static evaluation in centipawns from white's point of view.
int evaluate(ch.Chess g) {
  var s = 0;
  for (var sq = 0; sq < 128; sq++) {
    if (sq & 0x88 != 0) continue;
    final p = g.board[sq];
    if (p == null) continue;
    final rank = sq >> 4; // 0 = rank 8
    final file = sq & 7;
    final t = p.type.name;
    final idx = p.color == ch.Color.WHITE ? rank * 8 + file : (7 - rank) * 8 + file;
    final v = _value[t]! + _pst[t]![idx];
    s += p.color == ch.Color.WHITE ? v : -v;
  }
  return s;
}

int _search(ch.Chess g, int depth, int alpha, int beta, bool maxing) {
  if (depth == 0) return evaluate(g);
  final moves = g.generate_moves();
  if (moves.isEmpty) {
    if (g.in_check) return maxing ? -100000 - depth : 100000 + depth;
    return 0;
  }
  // Captures first for better pruning.
  moves.sort((a, b) => (b.captured == null ? 0 : _value[b.captured!.name]!).compareTo(a.captured == null ? 0 : _value[a.captured!.name]!));
  if (maxing) {
    var v = -1 << 30;
    for (final m in moves) {
      g.make_move(m);
      v = max(v, _search(g, depth - 1, alpha, beta, false));
      g.undo_move();
      alpha = max(alpha, v);
      if (alpha >= beta) break;
    }
    return v;
  } else {
    var v = 1 << 30;
    for (final m in moves) {
      g.make_move(m);
      v = min(v, _search(g, depth - 1, alpha, beta, true));
      g.undo_move();
      beta = min(beta, v);
      if (alpha >= beta) break;
    }
    return v;
  }
}

/// Input: {'fen': String, 'level': 0..4}. Output: {'from','to','promotion'}.
Map<String, String?> pickMove(Map<String, Object> args) {
  final g = ch.Chess.fromFEN(args['fen'] as String);
  final level = args['level'] as int;
  final moves = g.generate_moves();
  final rnd = Random();
  if (moves.isEmpty) return {};
  ch.Move pick;
  if (level == 0 && rnd.nextDouble() < 0.5) {
    pick = moves[rnd.nextInt(moves.length)];
  } else {
    final depth = [1, 2, 2, 3, 3][level];
    final white = g.turn == ch.Color.WHITE;
    moves.shuffle(rnd);
    var best = white ? -1 << 30 : 1 << 30;
    pick = moves.first;
    for (final m in moves) {
      g.make_move(m);
      var v = _search(g, depth - 1, -1 << 30, 1 << 30, !white);
      g.undo_move();
      if (level <= 1) v += rnd.nextInt(60) - 30; // a little sloppiness on easy levels
      if (white ? v > best : v < best) {
        best = v;
        pick = m;
      }
    }
  }
  return {'from': pick.fromAlgebraic, 'to': pick.toAlgebraic, 'promotion': pick.promotion?.name};
}

/// Material the side to move can win immediately with its best capture (used to spot blunders).
int bestImmediateGain(ch.Chess g) {
  final before = evaluate(g);
  final white = g.turn == ch.Color.WHITE;
  var gain = 0;
  for (final m in g.generate_moves()) {
    if (m.captured == null) continue;
    g.make_move(m);
    // Opponent may recapture: take their best reply into account.
    final after = _search(g, 1, -1 << 30, 1 << 30, !white);
    g.undo_move();
    final delta = white ? after - before : before - after;
    gain = max(gain, delta);
  }
  return gain;
}
