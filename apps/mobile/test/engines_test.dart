import 'package:chess/chess.dart' as ch;
import 'package:flutter_test/flutter_test.dart';
import 'package:nannos/games/checkers.dart';
import 'package:nannos/games/chess_ai.dart';
import 'package:nannos/games/connect4.dart';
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
          t.cells[t.bestMove(2)] = 'O';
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

  test('chess: verbose moves for a square and AI picks a legal move', () {
    final g = ch.Chess();
    final from = g.moves({'square': 'e2', 'verbose': true}).cast<Map>();
    expect(from.map((m) => m['to']).toSet(), {'e3', 'e4'});
    g.move({'from': 'e2', 'to': 'e4'});
    for (final level in [0, 2, 4]) {
      final m = pickMove({'fen': g.fen, 'level': level});
      final legal = g.moves({'verbose': true}).cast<Map>().map((x) => '${x['from']}${x['to']}').toSet();
      expect(legal.contains('${m['from']}${m['to']}'), isTrue);
    }
  });

  test('chess: AI grabs a hanging queen', () {
    // Black to move can capture the white queen on d5 with the knight on f6... set up a simple position.
    final g = ch.Chess.fromFEN('rnb1kb1r/pppppppp/5n2/3Q4/8/8/PPPP1PPP/RNB1KBNR b KQkq - 0 1');
    final m = pickMove({'fen': g.fen, 'level': 2});
    expect(m['to'], 'd5');
  });
}
