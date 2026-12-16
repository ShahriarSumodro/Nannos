import 'package:chess/chess.dart' as ch;
import 'package:chess_vectors_flutter/chess_vectors_flutter.dart' as cv;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/chess_ai.dart';
import '../services/device_hub.dart';
import '../services/protocol.dart';
import '../widgets/buddy_bar.dart';

class ChessScreen extends StatefulWidget {
  const ChessScreen({super.key});
  @override
  State<ChessScreen> createState() => _S();
}

const _files = 'abcdefgh';
const _worth = {'p': 1, 'n': 3, 'b': 3, 'r': 5, 'q': 9, 'k': 0};

class _S extends State<ChessScreen> {
  var g = ch.Chess();
  var level = 1;
  String? selected;
  String? lastFrom, lastTo;
  var busy = false;
  var says = 'You play white. Your move!';
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('chess', GameMoment.start));
  }

  List<Map> _legalFrom(String sq) => g.moves({'square': sq, 'verbose': true}).cast<Map>();

  void _tap(String sq) {
    if (busy || g.game_over) return;
    final piece = g.get(sq);
    if (piece != null && piece.color == ch.Color.WHITE) {
      HapticFeedback.selectionClick();
      setState(() => selected = sq);
      return;
    }
    if (selected == null) return;
    final legal = _legalFrom(selected!).where((m) => m['to'] == sq).toList();
    if (legal.isEmpty) {
      setState(() => selected = null);
      return;
    }
    _playerMove(selected!, sq, legal.any((m) => m['promotion'] != null));
  }

  Future<void> _playerMove(String from, String to, bool promotes) async {
    var promo = 'q';
    if (promotes) {
      promo = await showModalBottomSheet<String>(
            context: context,
            builder: (_) => SafeArea(
              child: Wrap(children: [
                for (final p in const [('q', 'Queen'), ('r', 'Rook'), ('b', 'Bishop'), ('n', 'Knight')])
                  ListTile(title: Text('Promote to ${p.$2}'), onTap: () => Navigator.pop(context, p.$1)),
              ]),
            ),
          ) ??
          'q';
    }
    final captured = g.get(to);
    g.move({'from': from, 'to': to, 'promotion': promo});
    HapticFeedback.lightImpact();
    setState(() {
      selected = null;
      lastFrom = from;
      lastTo = to;
    });
    if (_end()) return;

    // How did the player do? Big capture = great move, hanging material = blunder.
    final gain = bestImmediateGain(ch.Chess.fromFEN(g.fen));
    if (captured != null && _worth[captured.type.name]! >= 3) {
      hub.game('chess', GameMoment.playerCaptured);
      setState(() => says = 'My ${_name(captured.type.name)}! Noooo.');
    } else if (gain >= 250) {
      hub.game('chess', GameMoment.playerBlunder);
      setState(() => says = 'Ooh… are you sure about that?');
    } else if (g.in_check) {
      hub.game('chess', GameMoment.check);
      setState(() => says = 'Check?! Hmm…');
    } else {
      hub.game('chess', GameMoment.nannosThinking);
      setState(() => says = 'Thinking…');
    }
    busy = true;
    await Future.delayed(const Duration(milliseconds: 700));
    final t0 = DateTime.now();
    final m = await compute(pickMove, <String, Object>{'fen': g.fen, 'level': level});
    final spent = DateTime.now().difference(t0);
    if (spent < const Duration(milliseconds: 600)) await Future.delayed(const Duration(milliseconds: 600) - spent);
    if (!mounted || m.isEmpty) return;
    final took = g.get(m['to']!);
    g.move({'from': m['from'], 'to': m['to'], 'promotion': m['promotion'] ?? 'q'});
    setState(() {
      busy = false;
      lastFrom = m['from'];
      lastTo = m['to'];
    });
    if (_end()) return;
    if (g.in_check) {
      hub.game('chess', GameMoment.nannosCaptured);
      setState(() => says = 'Check! Your king is in trouble.');
    } else if (took != null) {
      hub.game('chess', GameMoment.nannosCaptured);
      setState(() => says = 'Yoink! Your ${_name(took.type.name)} is mine.');
    } else {
      hub.game('chess', GameMoment.playerTurn);
      setState(() => says = 'Your move. I\'m watching…');
    }
  }

  String _name(String t) => const {'p': 'pawn', 'n': 'knight', 'b': 'bishop', 'r': 'rook', 'q': 'queen', 'k': 'king'}[t]!;

  bool _end() {
    if (!g.game_over) return false;
    setState(() {
      busy = false;
      if (g.in_checkmate) {
        final whiteLost = g.turn == ch.Color.WHITE;
        says = whiteLost ? 'Checkmate! I win!' : 'Checkmate… you beat me!';
        hub.game('chess', whiteLost ? GameMoment.nannosWins : GameMoment.playerWins);
      } else {
        says = 'It\'s a draw. Respect.';
        hub.game('chess', GameMoment.draw);
      }
    });
    return true;
  }

  void _undo() {
    if (busy || g.history.length < 2) return;
    g.undo_move();
    g.undo_move();
    setState(() {
      selected = lastFrom = lastTo = null;
      says = 'Fine, take it back. I saw nothing.';
    });
    hub.express(Expression.wink, hold: const Duration(milliseconds: 1200));
  }

  Widget _piece(ch.Piece p, double s) {
    final w = p.color == ch.Color.WHITE;
    switch (p.type.name) {
      case 'p':
        return w ? cv.WhitePawn(size: s) : cv.BlackPawn(size: s);
      case 'n':
        return w ? cv.WhiteKnight(size: s) : cv.BlackKnight(size: s);
      case 'b':
        return w ? cv.WhiteBishop(size: s) : cv.BlackBishop(size: s);
      case 'r':
        return w ? cv.WhiteRook(size: s) : cv.BlackRook(size: s);
      case 'q':
        return w ? cv.WhiteQueen(size: s) : cv.BlackQueen(size: s);
      default:
        return w ? cv.WhiteKing(size: s) : cv.BlackKing(size: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final targets = selected == null ? <String>{} : _legalFrom(selected!).map((m) => m['to'] as String).toSet();
    return GameScaffold(
      title: 'Chess',
      says: says,
      levels: const ['Rookie', 'Casual', 'Club', 'Strong', 'Master'],
      level: level,
      onLevel: (l) => setState(() => level = l),
      board: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: LayoutBuilder(builder: (context, box) {
            final s = box.maxWidth / 8;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
              itemCount: 64,
              itemBuilder: (_, i) {
                final rank = 8 - i ~/ 8;
                final file = _files[i % 8];
                final sq = '$file$rank';
                final dark = (i ~/ 8 + i % 8).isOdd;
                final p = g.get(sq);
                final hl = sq == lastFrom || sq == lastTo || sq == selected;
                return Semantics(
                  button: true,
                  label: '$sq ${p == null ? 'empty' : '${p.color == ch.Color.WHITE ? 'white' : 'black'} ${_name(p.type.name)}'}',
                  child: GestureDetector(
                    onTap: () => _tap(sq),
                    child: Container(
                      color: hl ? const Color(0xFFFFE08A) : (dark ? const Color(0xFFB79CFF) : const Color(0xFFF3EDFF)),
                      child: Stack(alignment: Alignment.center, children: [
                        if (p != null) _piece(p, s * 0.9),
                        if (targets.contains(sq))
                          Container(
                            width: p == null ? s * 0.28 : s * 0.9,
                            height: p == null ? s * 0.28 : s * 0.9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: p == null ? C.ink.withValues(alpha: 0.25) : null,
                              border: p == null ? null : Border.all(color: C.ink.withValues(alpha: 0.35), width: 4),
                            ),
                          ),
                        if (i % 8 == 0) Positioned(left: 3, top: 2, child: Text('$rank', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: C.ink.withValues(alpha: 0.5)))),
                        if (i ~/ 8 == 7) Positioned(right: 3, bottom: 1, child: Text(file, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: C.ink.withValues(alpha: 0.5)))),
                      ]),
                    ),
                  ),
                );
              },
            );
          }),
        ),
      ),
      controls: [
        OutlinedButton.icon(onPressed: _undo, icon: const Icon(Icons.undo_rounded), label: const Text('Undo')),
        FilledButton.icon(
          onPressed: () {
            setState(() {
              g = ch.Chess();
              selected = lastFrom = lastTo = null;
              busy = false;
              says = 'New game. You play white!';
            });
            hub.game('chess', GameMoment.start);
          },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('New game'),
        ),
      ],
    );
  }
}
