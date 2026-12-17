import 'dart:math';
import 'dart:typed_data';

/// Nannos' own chess engine.
///
/// 0x88 board, pseudo-legal move generation with legality checked on make,
/// iterative deepening alpha-beta (PVS) with a transposition table, quiescence
/// search, null-move pruning, late-move reductions, killer and history move
/// ordering, and a tapered evaluation. Pure Dart, so it runs on Android, iOS
/// and the web preview. On phones it runs in a background isolate (`compute`).
///
/// Strength is tuned per level to roughly play like a 500, 1000, 1500 and
/// 2000 rated human (see [ChessLevel]); those numbers are estimates.

const int kP = 1, kN = 2, kB = 3, kR = 4, kQ = 5, kK = 6;
const int _inf = 1 << 28;
const int mateScore = 30000;

// Hash keys are 31-bit so they behave the same on native and on the web.
final _rng = Random(20261217);
final List<int> _zPiece1 = List.generate(16 * 128, (_) => _rng.nextInt(1 << 31));
final List<int> _zPiece2 = List.generate(16 * 128, (_) => _rng.nextInt(1 << 31));
final List<int> _zCastle1 = List.generate(16, (_) => _rng.nextInt(1 << 31));
final List<int> _zCastle2 = List.generate(16, (_) => _rng.nextInt(1 << 31));
final List<int> _zEp1 = List.generate(8, (_) => _rng.nextInt(1 << 31));
final List<int> _zEp2 = List.generate(8, (_) => _rng.nextInt(1 << 31));
final int _zSide1 = _rng.nextInt(1 << 31), _zSide2 = _rng.nextInt(1 << 31);

const _knightD = [-33, -31, -18, -14, 14, 18, 31, 33];
const _kingD = [-17, -16, -15, -1, 1, 15, 16, 17];
const _diagD = [-17, -15, 15, 17];
const _orthD = [-16, -1, 1, 16];

// Values: midgame / endgame, by piece type index (0 unused).
const _mgVal = [0, 100, 320, 335, 500, 950, 0];
const _egVal = [0, 125, 290, 315, 530, 940, 0];
const _phaseInc = [0, 0, 1, 1, 2, 4, 0];
const _passedBonus = [0, 8, 14, 24, 42, 70, 110, 0]; // by ranks advanced (white view)

// Piece-square tables, white's view, a8..h8 first.
const _pstPawnMg = [
  0, 0, 0, 0, 0, 0, 0, 0, //
  50, 50, 50, 50, 50, 50, 50, 50,
  10, 10, 20, 30, 30, 20, 10, 10,
  5, 5, 10, 25, 25, 10, 5, 5,
  0, 0, 0, 22, 22, 0, 0, 0,
  5, -5, -10, 0, 0, -10, -5, 5,
  5, 10, 10, -20, -20, 10, 10, 5,
  0, 0, 0, 0, 0, 0, 0, 0,
];
const _pstPawnEg = [
  0, 0, 0, 0, 0, 0, 0, 0, //
  80, 80, 80, 80, 80, 80, 80, 80,
  50, 50, 50, 50, 50, 50, 50, 50,
  30, 30, 30, 30, 30, 30, 30, 30,
  15, 15, 15, 15, 15, 15, 15, 15,
  5, 5, 5, 5, 5, 5, 5, 5,
  0, 0, 0, 0, 0, 0, 0, 0,
  0, 0, 0, 0, 0, 0, 0, 0,
];
const _pstKnight = [
  -50, -40, -30, -30, -30, -30, -40, -50, //
  -40, -20, 0, 0, 0, 0, -20, -40,
  -30, 0, 10, 15, 15, 10, 0, -30,
  -30, 5, 15, 20, 20, 15, 5, -30,
  -30, 0, 15, 20, 20, 15, 0, -30,
  -30, 5, 10, 15, 15, 10, 5, -30,
  -40, -20, 0, 5, 5, 0, -20, -40,
  -50, -40, -30, -30, -30, -30, -40, -50,
];
const _pstBishop = [
  -20, -10, -10, -10, -10, -10, -10, -20, //
  -10, 0, 0, 0, 0, 0, 0, -10,
  -10, 0, 5, 10, 10, 5, 0, -10,
  -10, 5, 5, 10, 10, 5, 5, -10,
  -10, 0, 10, 10, 10, 10, 0, -10,
  -10, 10, 10, 10, 10, 10, 10, -10,
  -10, 5, 0, 0, 0, 0, 5, -10,
  -20, -10, -10, -10, -10, -10, -10, -20,
];
const _pstRook = [
  0, 0, 0, 0, 0, 0, 0, 0, //
  5, 10, 10, 10, 10, 10, 10, 5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  0, 0, 0, 5, 5, 0, 0, 0,
];
const _pstQueen = [
  -20, -10, -10, -5, -5, -10, -10, -20, //
  -10, 0, 0, 0, 0, 0, 0, -10,
  -10, 0, 5, 5, 5, 5, 0, -10,
  -5, 0, 5, 5, 5, 5, 0, -5,
  0, 0, 5, 5, 5, 5, 0, -5,
  -10, 5, 5, 5, 5, 5, 0, -10,
  -10, 0, 5, 0, 0, 0, 0, -10,
  -20, -10, -10, -5, -5, -10, -10, -20,
];
const _pstKingMg = [
  -30, -40, -40, -50, -50, -40, -40, -30, //
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -20, -30, -30, -40, -40, -30, -30, -20,
  -10, -20, -20, -20, -20, -20, -20, -10,
  20, 20, 0, 0, 0, 0, 20, 20,
  20, 30, 10, 0, 0, 10, 30, 20,
];
const _pstKingEg = [
  -50, -40, -30, -20, -20, -30, -40, -50, //
  -30, -20, -10, 0, 0, -10, -20, -30,
  -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30,
  -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -30, 0, 0, 0, 0, -30, -30,
  -50, -30, -30, -30, -30, -30, -30, -50,
];
const _mgPst = [<int>[], _pstPawnMg, _pstKnight, _pstBishop, _pstRook, _pstQueen, _pstKingMg];
const _egPst = [<int>[], _pstPawnEg, _pstKnight, _pstBishop, _pstRook, _pstQueen, _pstKingEg];

final _castleMask = () {
  final m = List.filled(128, 15);
  m[112] = 15 & ~2; // a1
  m[119] = 15 & ~1; // h1
  m[116] = 15 & ~3; // e1
  m[0] = 15 & ~8; // a8
  m[7] = 15 & ~4; // h8
  m[4] = 15 & ~12; // e8
  return m;
}();

const startFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

String sqName(int sq) => '${'abcdefgh'[sq & 7]}${8 - (sq >> 4)}';
int sqParse(String s) => (8 - int.parse(s[1])) * 16 + 'abcdefgh'.indexOf(s[0]);

class ChessEngine {
  ChessEngine([String fen = startFen]) {
    _load(fen);
  }

  final b = Int8List(128);
  int side = 0, castle = 0, ep = -1, half = 0;
  final king = [0, 0];
  int h1 = 0, h2 = 0;

  final _stack = <int>[]; // 8 ints per ply: move, captured, castle, ep, half, h1, h2, capSq
  final _rep = <int>[];

  // Search state.
  static const _ttBits = 18;
  static const _ttMask = (1 << _ttBits) - 1;
  final _ttKey = Int32List(1 << _ttBits);
  final _ttMove = Int32List(1 << _ttBits);
  final _ttScore = Int32List(1 << _ttBits);
  final _ttDepth = Int8List(1 << _ttBits);
  final _ttFlag = Int8List(1 << _ttBits);
  final _killers = Int32List(256);
  final _history = Int32List(16 * 128);
  final _sw = Stopwatch();
  int _limit = 1000, nodes = 0, _rootBest = 0;
  bool _stop = false;

  void _load(String fen) {
    final parts = fen.split(' ');
    var row = 0, file = 0;
    for (final ch in parts[0].split('')) {
      if (ch == '/') {
        row++;
        file = 0;
      } else if (int.tryParse(ch) != null) {
        file += int.parse(ch);
      } else {
        final t = 'pnbrqk'.indexOf(ch.toLowerCase()) + 1;
        final c = ch == ch.toUpperCase() ? 0 : 1;
        final sq = row * 16 + file;
        b[sq] = t | c << 3;
        if (t == kK) king[c] = sq;
        file++;
      }
    }
    side = parts[1] == 'w' ? 0 : 1;
    castle = 0;
    if (parts.length > 2) {
      if (parts[2].contains('K')) castle |= 1;
      if (parts[2].contains('Q')) castle |= 2;
      if (parts[2].contains('k')) castle |= 4;
      if (parts[2].contains('q')) castle |= 8;
    }
    ep = parts.length > 3 && parts[3] != '-' ? sqParse(parts[3]) : -1;
    half = parts.length > 4 ? int.tryParse(parts[4]) ?? 0 : 0;
    h1 = h2 = 0;
    for (var sq = 0; sq < 128; sq++) {
      if (sq & 0x88 == 0 && b[sq] != 0) {
        h1 ^= _zPiece1[b[sq] * 128 + sq];
        h2 ^= _zPiece2[b[sq] * 128 + sq];
      }
    }
    h1 ^= _zCastle1[castle];
    h2 ^= _zCastle2[castle];
    if (ep != -1) {
      h1 ^= _zEp1[ep & 7];
      h2 ^= _zEp2[ep & 7];
    }
    if (side == 1) {
      h1 ^= _zSide1;
      h2 ^= _zSide2;
    }
  }

  // ---------------------------------------------------------------- moves

  /// Move = from | to << 7 | promo << 14 | flags << 17 (1 capture, 2 en passant, 4 castle, 8 double push).
  static int _mv(int from, int to, [int promo = 0, int flags = 0]) => from | to << 7 | promo << 14 | flags << 17;
  static int from(int m) => m & 127;
  static int to(int m) => (m >> 7) & 127;
  static int promo(int m) => (m >> 14) & 7;
  static int flags(int m) => m >> 17;

  void gen(List<int> out, {bool capturesOnly = false}) {
    final us = side, them = side ^ 1;
    for (var sq = 0; sq < 128; sq++) {
      if (sq & 0x88 != 0) {
        sq += 7;
        continue;
      }
      final p = b[sq];
      if (p == 0 || p >> 3 != us) continue;
      final t = p & 7;
      if (t == kP) {
        final dir = us == 0 ? -16 : 16;
        final promoRow = us == 0 ? 0 : 7;
        final startRow = us == 0 ? 6 : 1;
        final one = sq + dir;
        final promotes = one >> 4 == promoRow;
        if (b[one] == 0 && (!capturesOnly || promotes)) {
          if (promotes) {
            for (final pr in const [kQ, kN, kR, kB]) {
              out.add(_mv(sq, one, pr));
            }
          } else {
            out.add(_mv(sq, one));
            final two = one + dir;
            if (sq >> 4 == startRow && b[two] == 0) out.add(_mv(sq, two, 0, 8));
          }
        }
        for (final d in [dir - 1, dir + 1]) {
          final c = sq + d;
          if (c & 0x88 != 0) continue;
          final q = b[c];
          if (q != 0 && q >> 3 == them) {
            if (promotes) {
              for (final pr in const [kQ, kN, kR, kB]) {
                out.add(_mv(sq, c, pr, 1));
              }
            } else {
              out.add(_mv(sq, c, 0, 1));
            }
          } else if (c == ep) {
            out.add(_mv(sq, c, 0, 3));
          }
        }
      } else if (t == kN || t == kK) {
        for (final d in t == kN ? _knightD : _kingD) {
          final c = sq + d;
          if (c & 0x88 != 0) continue;
          final q = b[c];
          if (q == 0) {
            if (!capturesOnly) out.add(_mv(sq, c));
          } else if (q >> 3 == them) {
            out.add(_mv(sq, c, 0, 1));
          }
        }
        if (t == kK && !capturesOnly) _genCastles(out, sq);
      } else {
        final dirs = t == kB ? _diagD : (t == kR ? _orthD : _kingD);
        for (final d in dirs) {
          var c = sq + d;
          while (c & 0x88 == 0) {
            final q = b[c];
            if (q == 0) {
              if (!capturesOnly) out.add(_mv(sq, c));
            } else {
              if (q >> 3 == them) out.add(_mv(sq, c, 0, 1));
              break;
            }
            c += d;
          }
        }
      }
    }
  }

  void _genCastles(List<int> out, int sq) {
    if (side == 0 && sq == 116) {
      if (castle & 1 != 0 && b[117] == 0 && b[118] == 0 && b[119] == kR && !attacked(116, 1) && !attacked(117, 1) && !attacked(118, 1)) out.add(_mv(116, 118, 0, 4));
      if (castle & 2 != 0 && b[115] == 0 && b[114] == 0 && b[113] == 0 && b[112] == kR && !attacked(116, 1) && !attacked(115, 1) && !attacked(114, 1)) out.add(_mv(116, 114, 0, 4));
    } else if (side == 1 && sq == 4) {
      if (castle & 4 != 0 && b[5] == 0 && b[6] == 0 && b[7] == (kR | 8) && !attacked(4, 0) && !attacked(5, 0) && !attacked(6, 0)) out.add(_mv(4, 6, 0, 4));
      if (castle & 8 != 0 && b[3] == 0 && b[2] == 0 && b[1] == 0 && b[0] == (kR | 8) && !attacked(4, 0) && !attacked(3, 0) && !attacked(2, 0)) out.add(_mv(4, 2, 0, 4));
    }
  }

  bool attacked(int sq, int by) {
    final pd = by == 0 ? 16 : -16;
    final pawn = kP | by << 3;
    var c = sq + pd - 1;
    if (c & 0x88 == 0 && b[c] == pawn) return true;
    c = sq + pd + 1;
    if (c & 0x88 == 0 && b[c] == pawn) return true;
    final knight = kN | by << 3, kingP = kK | by << 3;
    for (final d in _knightD) {
      c = sq + d;
      if (c & 0x88 == 0 && b[c] == knight) return true;
    }
    for (final d in _kingD) {
      c = sq + d;
      if (c & 0x88 == 0 && b[c] == kingP) return true;
    }
    final bishop = kB | by << 3, rook = kR | by << 3, queen = kQ | by << 3;
    for (final d in _diagD) {
      c = sq + d;
      while (c & 0x88 == 0) {
        final q = b[c];
        if (q != 0) {
          if (q == bishop || q == queen) return true;
          break;
        }
        c += d;
      }
    }
    for (final d in _orthD) {
      c = sq + d;
      while (c & 0x88 == 0) {
        final q = b[c];
        if (q != 0) {
          if (q == rook || q == queen) return true;
          break;
        }
        c += d;
      }
    }
    return false;
  }

  bool get inCheck => attacked(king[side], side ^ 1);

  /// Plays [m]; returns false (and takes it back) if it leaves the mover in check.
  bool make(int m) {
    final f = from(m), t = to(m), pr = promo(m), fl = flags(m);
    final p = b[f];
    var capSq = t;
    if (fl & 2 != 0) capSq = side == 0 ? t + 16 : t - 16;
    final cap = b[capSq];
    _stack
      ..add(m)
      ..add(cap)
      ..add(castle)
      ..add(ep)
      ..add(half)
      ..add(h1)
      ..add(h2)
      ..add(capSq);
    _rep.add(h1);

    if (ep != -1) {
      h1 ^= _zEp1[ep & 7];
      h2 ^= _zEp2[ep & 7];
    }
    h1 ^= _zCastle1[castle];
    h2 ^= _zCastle2[castle];
    if (cap != 0) {
      h1 ^= _zPiece1[cap * 128 + capSq];
      h2 ^= _zPiece2[cap * 128 + capSq];
      b[capSq] = 0;
    }
    h1 ^= _zPiece1[p * 128 + f];
    h2 ^= _zPiece2[p * 128 + f];
    b[f] = 0;
    final np = pr != 0 ? (pr | side << 3) : p;
    b[t] = np;
    h1 ^= _zPiece1[np * 128 + t];
    h2 ^= _zPiece2[np * 128 + t];
    if (p & 7 == kK) {
      king[side] = t;
      if (fl & 4 != 0) {
        final (rf, rt) = switch (t) { 118 => (119, 117), 114 => (112, 115), 6 => (7, 5), _ => (0, 3) };
        final rook = b[rf];
        b[rf] = 0;
        b[rt] = rook;
        h1 ^= _zPiece1[rook * 128 + rf] ^ _zPiece1[rook * 128 + rt];
        h2 ^= _zPiece2[rook * 128 + rf] ^ _zPiece2[rook * 128 + rt];
      }
    }
    castle &= _castleMask[f] & _castleMask[t];
    h1 ^= _zCastle1[castle];
    h2 ^= _zCastle2[castle];
    ep = fl & 8 != 0 ? (f + t) >> 1 : -1;
    if (ep != -1) {
      h1 ^= _zEp1[ep & 7];
      h2 ^= _zEp2[ep & 7];
    }
    half = (p & 7 == kP || cap != 0) ? 0 : half + 1;
    side ^= 1;
    h1 ^= _zSide1;
    h2 ^= _zSide2;
    if (attacked(king[side ^ 1], side)) {
      unmake();
      return false;
    }
    return true;
  }

  void unmake() {
    final n = _stack.length - 8;
    final m = _stack[n], cap = _stack[n + 1], capSq = _stack[n + 7];
    castle = _stack[n + 2];
    ep = _stack[n + 3];
    half = _stack[n + 4];
    h1 = _stack[n + 5];
    h2 = _stack[n + 6];
    _stack.length = n;
    _rep.removeLast();
    side ^= 1;
    final f = from(m), t = to(m), fl = flags(m);
    final moved = promo(m) != 0 ? (kP | side << 3) : b[t];
    b[f] = moved;
    b[t] = 0;
    if (cap != 0) b[capSq] = cap;
    if (moved & 7 == kK) {
      king[side] = f;
      if (fl & 4 != 0) {
        final (rf, rt) = switch (t) { 118 => (119, 117), 114 => (112, 115), 6 => (7, 5), _ => (0, 3) };
        b[rf] = b[rt];
        b[rt] = 0;
      }
    }
  }

  void _makeNull() {
    _stack
      ..add(ep)
      ..add(h1)
      ..add(h2);
    _rep.add(h1);
    if (ep != -1) {
      h1 ^= _zEp1[ep & 7];
      h2 ^= _zEp2[ep & 7];
    }
    ep = -1;
    side ^= 1;
    h1 ^= _zSide1;
    h2 ^= _zSide2;
  }

  void _unmakeNull() {
    final n = _stack.length - 3;
    ep = _stack[n];
    h1 = _stack[n + 1];
    h2 = _stack[n + 2];
    _stack.length = n;
    _rep.removeLast();
    side ^= 1;
  }

  List<int> legalMoves() {
    final ms = <int>[], out = <int>[];
    gen(ms);
    for (final m in ms) {
      if (make(m)) {
        unmake();
        out.add(m);
      }
    }
    return out;
  }

  String uci(int m) => '${sqName(from(m))}${sqName(to(m))}${promo(m) == 0 ? '' : ' nbrq'[promo(m) - 1]}';

  /// Plays a move given as "e2e4" / "e7e8q". Returns false if it is not legal here.
  bool playUci(String s) {
    for (final m in legalMoves()) {
      if (uci(m) == s || (s.length == 4 && promo(m) == kQ && uci(m).substring(0, 4) == s)) {
        make(m);
        return true;
      }
    }
    return false;
  }

  int perft(int depth) {
    if (depth == 0) return 1;
    final ms = <int>[];
    gen(ms);
    var n = 0;
    for (final m in ms) {
      if (make(m)) {
        n += perft(depth - 1);
        unmake();
      }
    }
    return n;
  }

  // ------------------------------------------------------------- evaluation

  /// Static evaluation in centipawns from the side to move's point of view.
  int evaluate() {
    var mgW = 0, mgB = 0, egW = 0, egB = 0, phase = 0;
    final wPawnFiles = Int8List(8), bPawnFiles = Int8List(8);
    final wMaxRow = List.filled(8, -1), bMinRow = List.filled(8, 8);
    final wMinRow = List.filled(8, 8), bMaxRow = List.filled(8, -1);
    var wBishops = 0, bBishops = 0;
    for (var sq = 0; sq < 128; sq++) {
      if (sq & 0x88 != 0) {
        sq += 7;
        continue;
      }
      final p = b[sq];
      if (p == 0) continue;
      final t = p & 7, row = sq >> 4, file = sq & 7;
      phase += _phaseInc[t];
      if (p >> 3 == 0) {
        final i = row * 8 + file;
        mgW += _mgVal[t] + _mgPst[t][i];
        egW += _egVal[t] + _egPst[t][i];
        if (t == kP) {
          wPawnFiles[file]++;
          if (row > wMaxRow[file]) wMaxRow[file] = row;
          if (row < wMinRow[file]) wMinRow[file] = row;
        } else if (t == kB) {
          wBishops++;
        }
      } else {
        final i = (7 - row) * 8 + file;
        mgB += _mgVal[t] + _mgPst[t][i];
        egB += _egVal[t] + _egPst[t][i];
        if (t == kP) {
          bPawnFiles[file]++;
          if (row < bMinRow[file]) bMinRow[file] = row;
          if (row > bMaxRow[file]) bMaxRow[file] = row;
        } else if (t == kB) {
          bBishops++;
        }
      }
    }
    // Pawn structure, passed pawns, rooks on open files.
    for (var f = 0; f < 8; f++) {
      if (wPawnFiles[f] > 1) {
        mgW -= 12 * (wPawnFiles[f] - 1);
        egW -= 18 * (wPawnFiles[f] - 1);
      }
      if (bPawnFiles[f] > 1) {
        mgB -= 12 * (bPawnFiles[f] - 1);
        egB -= 18 * (bPawnFiles[f] - 1);
      }
      final wIso = wPawnFiles[f] > 0 && (f == 0 || wPawnFiles[f - 1] == 0) && (f == 7 || wPawnFiles[f + 1] == 0);
      final bIso = bPawnFiles[f] > 0 && (f == 0 || bPawnFiles[f - 1] == 0) && (f == 7 || bPawnFiles[f + 1] == 0);
      if (wIso) mgW -= 10;
      if (bIso) mgB -= 10;
      // White's most advanced pawn on this file is passed if no black pawn can stop it.
      if (wPawnFiles[f] > 0) {
        final r = wMinRow[f];
        var passed = true;
        for (var ff = max(0, f - 1); ff <= min(7, f + 1); ff++) {
          if (bPawnFiles[ff] > 0 && bMinRow[ff] < r) passed = false;
        }
        if (passed) {
          final adv = 6 - r + 1;
          egW += _passedBonus[adv.clamp(0, 7)];
          mgW += _passedBonus[adv.clamp(0, 7)] ~/ 2;
        }
      }
      if (bPawnFiles[f] > 0) {
        final r = bMaxRow[f];
        var passed = true;
        for (var ff = max(0, f - 1); ff <= min(7, f + 1); ff++) {
          if (wPawnFiles[ff] > 0 && wMaxRow[ff] > r) passed = false;
        }
        if (passed) {
          final adv = r - 1 + 1;
          egB += _passedBonus[adv.clamp(0, 7)];
          mgB += _passedBonus[adv.clamp(0, 7)] ~/ 2;
        }
      }
    }
    for (var sq = 0; sq < 128; sq++) {
      if (sq & 0x88 != 0) {
        sq += 7;
        continue;
      }
      final p = b[sq];
      if (p & 7 != kR) continue;
      final f = sq & 7;
      if (p >> 3 == 0) {
        if (wPawnFiles[f] == 0) mgW += bPawnFiles[f] == 0 ? 20 : 10;
      } else {
        if (bPawnFiles[f] == 0) mgB += wPawnFiles[f] == 0 ? 20 : 10;
      }
    }
    if (wBishops >= 2) {
      mgW += 30;
      egW += 50;
    }
    if (bBishops >= 2) {
      mgB += 30;
      egB += 50;
    }
    final ph = min(phase, 24);
    final score = ((mgW - mgB) * ph + (egW - egB) * (24 - ph)) ~/ 24;
    return (side == 0 ? score : -score) + 10; // small tempo bonus
  }

  bool _hasPieces(int c) {
    for (var sq = 0; sq < 128; sq++) {
      if (sq & 0x88 != 0) {
        sq += 7;
        continue;
      }
      final p = b[sq];
      if (p != 0 && p >> 3 == c && p & 7 != kP && p & 7 != kK) return true;
    }
    return false;
  }

  bool _isRep() {
    final stop = max(0, _rep.length - half);
    for (var i = _rep.length - 2; i >= stop; i -= 2) {
      if (_rep[i] == h1) return true;
    }
    return false;
  }

  // ------------------------------------------------------------------ search

  bool get _timeUp => _sw.elapsedMilliseconds > _limit;

  int _qs(int alpha, int beta, int ply) {
    if ((++nodes & 2047) == 0 && _timeUp) _stop = true;
    if (_stop) return 0;
    final stand = evaluate();
    if (ply >= 100) return stand;
    if (stand >= beta) return stand;
    if (stand > alpha) alpha = stand;
    final moves = <int>[];
    gen(moves, capturesOnly: true);
    final scores = _order(moves, 0, ply);
    for (var i = 0; i < moves.length; i++) {
      _pick(moves, scores, i);
      final m = moves[i];
      // Delta pruning: even winning this piece cannot lift us to alpha.
      if (promo(m) == 0) {
        final victim = flags(m) & 2 != 0 ? kP : b[to(m)] & 7;
        if (stand + _mgVal[victim] + 200 < alpha) continue;
      }
      if (!make(m)) continue;
      final s = -_qs(-beta, -alpha, ply + 1);
      unmake();
      if (_stop) return 0;
      if (s > alpha) {
        alpha = s;
        if (s >= beta) return s;
      }
    }
    return alpha;
  }

  Int32List _order(List<int> moves, int ttm, int ply) {
    final s = Int32List(moves.length);
    for (var i = 0; i < moves.length; i++) {
      final m = moves[i];
      if (m == ttm) {
        s[i] = 1 << 29;
      } else if (flags(m) & 1 != 0) {
        final victim = flags(m) & 2 != 0 ? kP : b[to(m)] & 7;
        s[i] = 1000000 + victim * 10 - (b[from(m)] & 7) + (promo(m) == kQ ? 5000 : 0);
      } else if (promo(m) == kQ) {
        s[i] = 900000;
      } else if (ply < 128 && m == _killers[ply * 2]) {
        s[i] = 800000;
      } else if (ply < 128 && m == _killers[ply * 2 + 1]) {
        s[i] = 700000;
      } else {
        s[i] = _history[b[from(m)] * 128 + to(m)];
      }
    }
    return s;
  }

  static void _pick(List<int> moves, Int32List scores, int i) {
    var best = i;
    for (var j = i + 1; j < moves.length; j++) {
      if (scores[j] > scores[best]) best = j;
    }
    if (best != i) {
      final m = moves[i];
      moves[i] = moves[best];
      moves[best] = m;
      final s = scores[i];
      scores[i] = scores[best];
      scores[best] = s;
    }
  }

  int _search(int depth, int alpha, int beta, int ply, bool allowNull) {
    if (ply > 0 && (half >= 100 || _isRep())) return 0;
    final checked = inCheck;
    if (checked) depth++;
    if (depth <= 0) return _qs(alpha, beta, ply);
    if (ply >= 100) return evaluate();
    if ((++nodes & 2047) == 0 && _timeUp) _stop = true;
    if (_stop) return 0;
    final pv = beta - alpha > 1;

    final idx = h1 & _ttMask;
    var ttm = 0;
    if (_ttKey[idx] == h2 && _ttFlag[idx] != 0) {
      ttm = _ttMove[idx];
      if (!pv && ply > 0 && _ttDepth[idx] >= depth) {
        var s = _ttScore[idx];
        if (s > mateScore - 500) s -= ply;
        if (s < -mateScore + 500) s += ply;
        final f = _ttFlag[idx];
        if (f == 1 || (f == 2 && s >= beta) || (f == 3 && s <= alpha)) return s;
      }
    }

    if (allowNull && !pv && !checked && depth >= 3 && ply > 0 && _hasPieces(side) && evaluate() >= beta) {
      _makeNull();
      final s = -_search(depth - 3, -beta, -beta + 1, ply + 1, false);
      _unmakeNull();
      if (_stop) return 0;
      if (s >= beta) return beta;
    }

    final moves = <int>[];
    gen(moves);
    final scores = _order(moves, ttm, ply);
    final alpha0 = alpha;
    var legal = 0, best = -_inf, bestMove = 0;
    for (var i = 0; i < moves.length; i++) {
      _pick(moves, scores, i);
      final m = moves[i];
      if (!make(m)) continue;
      legal++;
      final quiet = flags(m) & 1 == 0 && promo(m) == 0;
      int s;
      if (legal == 1) {
        s = -_search(depth - 1, -beta, -alpha, ply + 1, true);
      } else {
        var r = 0;
        if (quiet && !checked && depth >= 3 && legal > 3 && m != _killers[ply * 2] && m != _killers[ply * 2 + 1] && !inCheck) {
          r = legal > 10 ? 2 : 1;
        }
        s = -_search(depth - 1 - r, -alpha - 1, -alpha, ply + 1, true);
        if (s > alpha && (r > 0 || s < beta)) s = -_search(depth - 1, -beta, -alpha, ply + 1, true);
      }
      unmake();
      if (_stop) return 0;
      if (s > best) {
        best = s;
        bestMove = m;
        if (ply == 0) _rootBest = m;
      }
      if (s > alpha) {
        alpha = s;
        if (s >= beta) {
          if (quiet) {
            if (_killers[ply * 2] != m) {
              _killers[ply * 2 + 1] = _killers[ply * 2];
              _killers[ply * 2] = m;
            }
            final hi = b[from(m)] * 128 + to(m);
            _history[hi] = min(_history[hi] + depth * depth, 600000);
          }
          break;
        }
      }
    }
    if (legal == 0) return checked ? -mateScore + ply : 0;

    var store = best;
    if (store > mateScore - 500) store += ply;
    if (store < -mateScore + 500) store -= ply;
    _ttKey[idx] = h2;
    _ttMove[idx] = bestMove;
    _ttScore[idx] = store;
    _ttDepth[idx] = depth;
    _ttFlag[idx] = best >= beta ? 2 : (best > alpha0 ? 1 : 3);
    return best;
  }

  void _resetSearch(int timeMs) {
    _sw
      ..reset()
      ..start();
    _limit = timeMs;
    _stop = false;
    nodes = 0;
    _killers.fillRange(0, _killers.length, 0);
    for (var i = 0; i < _history.length; i++) {
      _history[i] >>= 2;
    }
  }

  /// Full-strength search. Returns (move, score for the side to move). Move is 0 if the game is over.
  (int, int) think({int maxDepth = 64, int timeMs = 1500}) {
    _resetSearch(timeMs);
    var best = 0, bestScore = 0;
    for (var d = 1; d <= maxDepth; d++) {
      _rootBest = 0;
      final s = _search(d, -_inf, _inf, 0, false);
      if (_rootBest != 0) best = _rootBest;
      if (_stop) break;
      bestScore = s;
      if (s.abs() > mateScore - 200) break;
      if (_sw.elapsedMilliseconds > timeMs * 0.5) break;
    }
    if (best == 0) {
      final legal = legalMoves();
      if (legal.isNotEmpty) best = legal.first;
    }
    return (best, bestScore);
  }

  /// Scores every legal root move with a fixed-depth search (0 = static, -1 = static without captures check).
  List<(int, int)> scoreMoves(int depth, {bool quiesce = true}) {
    _resetSearch(8000);
    final out = <(int, int)>[];
    for (final m in legalMoves()) {
      make(m);
      final int s;
      if (depth <= 0) {
        s = quiesce ? -_qs(-_inf, _inf, 1) : -evaluate();
      } else {
        s = -_search(depth - 1, -_inf, _inf, 1, true);
      }
      unmake();
      out.add((m, s));
    }
    out.sort((a, b) => b.$2.compareTo(a.$2));
    return out;
  }
}

/// The four Nannos chess levels, approximate human ratings.
class ChessLevel {
  const ChessLevel(this.elo, this.name, this.blurb);
  final int elo;
  final String name, blurb;

  static const all = [
    ChessLevel(500, 'Beginner', 'Knows the moves, leaves pieces hanging, misses tactics.'),
    ChessLevel(1000, 'Casual', 'Grabs free material and spots simple threats, still blunders.'),
    ChessLevel(1500, 'Club', 'Solid tactics a few moves deep. Punishes loose pieces.'),
    ChessLevel(2000, 'Expert', 'Searches deep, plays sharp and rarely makes mistakes.'),
  ];
}

/// Picks Nannos' move. Runs inside `compute`.
/// Input: {'moves': List<String> uci from the start, 'level': 0..3}.
/// Output: {'move': uci or '', 'judge': eval before the move (white's view), 'after': eval after it (white's view)}.
Map<String, Object> nannosMove(Map<String, Object> args) {
  final e = ChessEngine();
  for (final m in (args['moves'] as List).cast<String>()) {
    e.playUci(m);
  }
  final level = args['level'] as int;
  final rnd = Random();
  final white = e.side == 0;
  int pov(int s) => white ? s : -s;

  final legal = e.legalMoves();
  if (legal.isEmpty) return {'move': '', 'judge': 0, 'after': 0};

  // How good is the position right now? Used for Nannos' reactions.
  final (_, judgeRaw) = e.think(maxDepth: 4, timeMs: 220);
  final judge = pov(judgeRaw);

  int pick;
  switch (level) {
    case 0: // ~500: greedy one-move look, very noisy, often random.
      if (rnd.nextDouble() < 0.3) {
        pick = legal[rnd.nextInt(legal.length)];
      } else {
        final scored = e.scoreMoves(0, quiesce: false);
        pick = _noisy(scored, 260, rnd);
      }
    case 1: // ~1000: two plies plus captures, sloppy.
      final scored = e.scoreMoves(2);
      pick = rnd.nextDouble() < 0.1 ? scored[rnd.nextInt(min(5, scored.length))].$1 : _noisy(scored, 110, rnd);
    case 2: // ~1500: three plies plus captures, small noise.
      final scored = e.scoreMoves(3);
      pick = _noisy(scored, 35, rnd);
    default: // ~2000: full search; a little variety in the opening.
      if (e._stack.length ~/ 8 < 8) {
        final scored = e.scoreMoves(3);
        final top = scored.where((s) => s.$2 >= scored.first.$2 - 15).toList();
        pick = top[rnd.nextInt(top.length)].$1;
      } else {
        pick = e.think(timeMs: 1700).$1;
      }
  }
  final uci = e.uci(pick);
  e.make(pick);
  final (_, afterRaw) = e.think(maxDepth: 3, timeMs: 160);
  final after = -pov(afterRaw); // side to move flipped
  return {'move': uci, 'judge': judge, 'after': after};
}

/// Best move for the side to move (used for hints). Input: {'moves': List<String>}.
String hintMove(Map<String, Object> args) {
  final e = ChessEngine();
  for (final m in (args['moves'] as List).cast<String>()) {
    e.playUci(m);
  }
  final (m, _) = e.think(timeMs: 700);
  return m == 0 ? '' : e.uci(m);
}

int _noisy(List<(int, int)> scored, int noise, Random rnd) {
  var best = scored.first.$1, bestV = -_inf;
  for (final (m, s) in scored) {
    final v = s + rnd.nextInt(noise * 2 + 1) - noise;
    if (v > bestV) {
      bestV = v;
      best = m;
    }
  }
  return best;
}
