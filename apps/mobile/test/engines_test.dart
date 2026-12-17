import 'package:chess/chess.dart' as ch;
import 'package:flutter_test/flutter_test.dart';
import 'package:nannos/games/checkers.dart';
import 'package:nannos/games/chess_engine.dart';
import 'package:nannos/games/connect4.dart';
import 'package:nannos/games/dots_boxes.dart';
import 'package:nannos/games/memory_match.dart';
import 'package:nannos/games/reversi.dart';
import 'package:nannos/games/rps.dart';
import 'dart:math';
import 'package:nannos/games/tictactoe.dart';

void main() {
  test('tic tac toe: unbeatable Nannos never loses to random play', () {
    for (var game = 0; game < 30; game++) {
      final t = TicTacToe();
      var turnX = true;
      while (!t.over) {
        if (turnX) {
          final free = [for (var i = 0; i < 9; i++) if (t.cells[i] == null) i]..shuffle();
          t.cells[free.first] = 'X';
        } else {
          t.cells[t.bestMove(3)] = 'O';
        }
        turnX = !turnX;
      }
      expect(t.winner(), isNot('X'));
    }
  });

  test('connect four: takes an immediate win', () {
    final g = Connect4();
    for (var c = 0; c < 3; c++) {
      g.drop(c, 2);
    }
    g.drop(6, 1);
    g.drop(6, 1);
    expect(g.bestMove(1), 3);
  });

  test('checkers: opening has 7 moves each and captures are forced', () {
    final g = Checkers();
    expect(g.moves(1).length, 7);
    expect(g.moves(2).length, 7);
    final b = Checkers()..b = List.filled(64, 0);
    b.b[5 * 8 + 2] = 1; // player man
    b.b[4 * 8 + 3] = 2; // Nannos man diagonally ahead
    final ms = b.moves(1);
    expect(ms.length, 1);
    expect(ms.first.captured, [4 * 8 + 3]);
  });

  test('chess engine: perft matches known node counts', () {
    expect(ChessEngine().perft(3), 8902);
    expect(ChessEngine().perft(4), 197281);
    // "Kiwipete": castling, en passant, promotions, pins.
    expect(ChessEngine('r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1').perft(3), 97862);
    expect(ChessEngine('8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1').perft(4), 43238);
    expect(ChessEngine('r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1').perft(3), 9467);
  });

  test('chess engine: make/unmake restores the hash', () {
    final e = ChessEngine();
    final h = (e.h1, e.h2);
    for (final m in e.legalMoves()) {
      e.make(m);
      e.unmake();
    }
    expect((e.h1, e.h2), h);
    // Same position via different move orders gives the same hash.
    final a = ChessEngine()..playUci('g1f3')..playUci('g8f6')..playUci('b1c3');
    final b = ChessEngine()..playUci('b1c3')..playUci('g8f6')..playUci('g1f3');
    expect((a.h1, a.h2), (b.h1, b.h2));
  });

  test('chess engine: finds mate in one and grabs a hanging queen', () {
    // Scholar's mate pattern: Qxf7#.
    final mate = ChessEngine('r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5Q2/PPPP1PPP/RNB1K1NR w KQkq - 0 1');
    final (m, s) = mate.think(timeMs: 1000);
    expect(mate.uci(m), 'f3f7');
    expect(s, greaterThan(mateScore - 100));
    final hang = ChessEngine('rnb1kb1r/pppppppp/5n2/3Q4/8/8/PPPP1PPP/RNB1KBNR b KQkq - 0 1');
    expect(hang.uci(hang.think(timeMs: 800).$1), 'f6d5');
  });

  test('chess engine: every level returns a legal move', () {
    final g = ch.Chess();
    g.move({'from': 'e2', 'to': 'e4'});
    final legal = g.moves({'verbose': true}).cast<Map>().map((x) => '${x['from']}${x['to']}').toSet();
    for (final level in [0, 1, 2, 3]) {
      final r = nannosMove({'moves': ['e2e4'], 'level': level});
      expect(legal.contains(r['move']), isTrue, reason: 'level $level played ${r['move']}');
    }
  });

  test('reversi: 4 opening moves, flips work, AI plays legal at every level', () {
    final g = Reversi();
    expect(g.moves(1).length, 4);
    final flipped = g.play(19, 1); // d3
    expect(flipped, [27]);
    expect(g.count(1), 4);
    for (var l = 0; l < 4; l++) {
      expect(g.moves(2).contains(g.bestMove(l)), isTrue);
    }
  });

  test('reversi: AI takes an available corner on hard', () {
    final g = Reversi()..b = List.filled(64, 0);
    g.b[9] = 1;
    g.b[18] = 2; // Nannos at c3 can capture b2 by playing a1
    g.b[27] = 2;
    g.b[36] = 1;
    expect(g.moves(2).contains(0), isTrue);
    expect(g.bestMove(2), 0);
  });

  test('dots and boxes: completing a box scores and AI grabs free boxes', () {
    final g = DotsBoxes();
    for (final e in DotsBoxes.boxEdges(0).take(3)) {
      expect(g.play(e, 1), isEmpty);
    }
    final last = DotsBoxes.boxEdges(0).last;
    for (var l = 1; l < 4; l++) {
      expect(DotsBoxes.copy(g).bestMove(l), last);
    }
    expect(g.play(last, 2), [0]);
    expect(g.score(2), 1);
  });

  test('dots and boxes: expert finishes a full game', () {
    final g = DotsBoxes();
    var who = 1;
    while (!g.over) {
      final e = g.bestMove(who == 2 ? 3 : 1);
      if (g.play(e, who).isEmpty) who = 3 - who;
    }
    expect(g.score(1) + g.score(2), 16);
  });

  test('memory match: Nannos uses a remembered pair', () {
    final g = MemoryMatch(8, rnd: Random(1));
    final a = 0;
    final b = g.cards.indexWhere((c) => c == g.cards[0], 1);
    g.see(a, 1, Random());
    g.see(b, 1, Random());
    final first = g.firstPick(Random());
    expect({a, b}.contains(first), isTrue);
    expect(g.secondPick(first, Random()), first == a ? b : a);
  });

  test('rock paper scissors: rules and the mind reader beats a loop', () {
    expect(Rps.result(0, 2), 1); // rock beats scissors
    expect(Rps.result(1, 0), 1); // paper beats rock
    expect(Rps.result(2, 1), 1); // scissors beat paper
    expect(Rps.result(1, 1), 0);
    final r = Rps();
    var nannos = 0;
    for (var i = 0; i < 60; i++) {
      final mine = i % 3; // rock, paper, scissors, repeat
      if (Rps.result(r.next(3), mine) == 1) nannos++;
      r.record(mine);
    }
    expect(nannos, greaterThan(35));
  });
}
