import 'package:chess/chess.dart' as ch;
import 'package:chess_vectors_flutter/chess_vectors_flutter.dart' as cv;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/chess_engine.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../services/protocol.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class ChessScreen extends StatefulWidget {
  const ChessScreen({super.key, required this.level});
  final int level;
  @override
  State<ChessScreen> createState() => _S();
}

const _files = 'abcdefgh';
const _worth = {'p': 1, 'n': 3, 'b': 3, 'r': 5, 'q': 9, 'k': 0};
const _start = {'p': 8, 'n': 2, 'b': 2, 'r': 2, 'q': 1};
ch.PieceType _pt(String t) => const {'p': ch.PieceType.PAWN, 'n': ch.PieceType.KNIGHT, 'b': ch.PieceType.BISHOP, 'r': ch.PieceType.ROOK, 'q': ch.PieceType.QUEEN}[t] ?? ch.PieceType.KING;
bool _isPromo(Map m) => (m['flags'] as String).contains('p');
const _names = {'p': 'pawn', 'n': 'knight', 'b': 'bishop', 'r': 'rook', 'q': 'queen', 'k': 'king'};

class _Anim {
  _Anim(this.piece, this.from, this.to, this.id, this.capture);
  final ch.Piece piece;
  final String from, to;
  final int id;
  final bool capture;
}

class _S extends State<ChessScreen> {
  var g = ch.Chess();
  final uci = <String>[];
  final san = <String>[];
  final fx = FxController();
  final moveScroll = ScrollController();
  String? selected, lastFrom, lastTo, hintFrom, hintTo, sparkSq;
  var sparkId = 0, animId = 0;
  _Anim? anim;
  var busy = false, thinking = false, over = false;
  var evalWhite = 0; // centipawns, white's view, after Nannos' last move
  var says = 'You play white. Your move!';
  DeviceHub get hub => context.read<DeviceHub>();
  ChessLevel get lv => ChessLevel.all[widget.level];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      hub.game('chess', GameMoment.start);
      says = '${lv.name} level. You play white, your move!';
      setState(() {});
    });
  }

  @override
  void dispose() {
    fx.dispose();
    moveScroll.dispose();
    super.dispose();
  }

  List<Map> _legalFrom(String sq) => g.moves({'square': sq, 'verbose': true}).cast<Map>();

  bool get _yourTurn => !busy && !over && g.turn == ch.Color.WHITE;

  void _tap(String sq) {
    if (!_yourTurn) return;
    final piece = g.get(sq);
    if (piece != null && piece.color == ch.Color.WHITE) {
      HapticFeedback.selectionClick();
      Sound.play(Sfx.tap, volume: 0.3);
      setState(() => selected = selected == sq ? null : sq);
      return;
    }
    if (selected == null) return;
    _tryMove(selected!, sq, animate: true);
  }

  void _tryMove(String from, String to, {required bool animate}) {
    final legal = _legalFrom(from).where((m) => m['to'] == to).toList();
    if (legal.isEmpty) {
      if (from != to) {
        Sound.play(Sfx.error, volume: 0.35);
        HapticFeedback.heavyImpact();
      }
      setState(() => selected = null);
      return;
    }
    _playerMove(from, to, legal.any(_isPromo), animate);
  }

  Future<String> _askPromotion() async {
    return await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (_) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Promote your pawn', style: display(22)),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  for (final p in const ['q', 'r', 'b', 'n'])
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.pop(context, p),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: C.sand, borderRadius: BorderRadius.circular(18)),
                        child: _piece(ch.Piece(_pt(p), ch.Color.WHITE), 56),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
        ) ??
        'q';
  }

  /// Plays a move on the board with animation, sound and haptics. Returns the captured piece.
  ch.Piece? _apply(String from, String to, String promo, {required bool animate}) {
    final mover = g.get(from)!;
    final verbose = g.moves({'verbose': true}).cast<Map>().firstWhere(
          (m) => m['from'] == from && m['to'] == to && (!_isPromo(m) || (m['san'] as String).contains('=${promo.toUpperCase()}')),
        );
    final enPassant = (verbose['flags'] as String).contains('e');
    final captured = enPassant ? ch.Piece(ch.PieceType.PAWN, mover.color == ch.Color.WHITE ? ch.Color.BLACK : ch.Color.WHITE) : g.get(to);
    g.move({'from': from, 'to': to, 'promotion': promo});
    uci.add('$from$to${_isPromo(verbose) ? promo : ''}');
    san.add(verbose['san'] as String);
    final capture = captured != null;
    setState(() {
      selected = null;
      hintFrom = hintTo = null;
      lastFrom = from;
      lastTo = to;
      anim = animate ? _Anim(g.get(to)!, from, to, ++animId, capture) : null;
      if (capture) {
        sparkSq = to;
        sparkId++;
      }
    });
    if (!animate) _landed(capture);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (moveScroll.hasClients) moveScroll.animateTo(moveScroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
    return captured;
  }

  void _landed(bool capture) {
    if (g.in_check) {
      Sound.play(Sfx.check);
      HapticFeedback.heavyImpact();
    } else {
      Sound.play(capture ? Sfx.capture : Sfx.move);
      capture ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    }
  }

  Future<void> _playerMove(String from, String to, bool promotes, bool animate) async {
    final promo = promotes ? await _askPromotion() : 'q';
    if (!mounted) return;
    final captured = _apply(from, to, promo, animate: animate);
    if (await _end()) return;

    if (g.in_check) {
      fx.flash('CHECK!', color: C.coralDeep);
      fx.shake();
      hub.game('chess', GameMoment.check);
      setState(() => says = 'Check?! Hmm… let me get out of this.');
    } else if (captured != null && _worth[captured.type.name]! >= 3) {
      fx.flash('+${_worth[captured.type.name]}', color: C.success);
      hub.game('chess', GameMoment.playerCaptured);
      setState(() => says = 'My ${_names[captured.type.name]}! Noooo.');
    } else {
      hub.game('chess', GameMoment.nannosThinking);
      setState(() => says = 'Thinking…');
    }
    await _nannosTurn();
  }

  Future<void> _nannosTurn() async {
    setState(() {
      busy = true;
      thinking = true;
    });
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    hub.game('chess', GameMoment.nannosThinking);
    final t0 = DateTime.now();
    final r = await compute(nannosMove, <String, Object>{'moves': List<String>.from(uci), 'level': widget.level});
    final spent = DateTime.now().difference(t0);
    if (spent < const Duration(milliseconds: 700)) await Future.delayed(const Duration(milliseconds: 700) - spent);
    if (!mounted || over) return;
    final m = r['move'] as String;
    if (m.isEmpty) return;
    final judge = r['judge'] as int;
    final swing = judge - evalWhite; // positive: the player's last move helped white

    final took = _apply(m.substring(0, 2), m.substring(2, 4), m.length > 4 ? m[4] : 'q', animate: true);
    setState(() {
      thinking = false;
      busy = false;
      evalWhite = r['after'] as int;
    });
    await Future.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    if (await _end()) return;
    if (g.in_check) {
      fx.flash('CHECK!', color: C.coralDeep);
      fx.shake();
      hub.game('chess', GameMoment.nannosCaptured);
      setState(() => says = 'Check! Your king is in trouble.');
    } else if (took != null && _worth[took.type.name]! >= 3) {
      hub.game('chess', GameMoment.nannosCaptured);
      setState(() => says = 'Yoink! Your ${_names[took.type.name]} is mine.');
    } else if (swing <= -180) {
      hub.game('chess', GameMoment.playerBlunder);
      setState(() => says = took != null ? 'Thanks for the ${_names[took.type.name]}! Careful…' : 'Ooh… I think you slipped there.');
    } else if (swing >= 150) {
      hub.game('chess', GameMoment.playerGreatMove);
      setState(() => says = 'Whoa. Great move. I need to focus.');
    } else {
      hub.game('chess', GameMoment.playerTurn);
      setState(() => says = took != null ? 'A fair trade. Your move.' : 'Your move. I\'m watching…');
    }
  }

  Future<bool> _end() async {
    if (!g.game_over) return false;
    over = true;
    busy = false;
    thinking = false;
    Outcome o;
    String title, sub;
    if (g.in_checkmate) {
      final whiteLost = g.turn == ch.Color.WHITE;
      o = whiteLost ? Outcome.lose : Outcome.win;
      title = whiteLost ? 'Checkmate. Nannos wins' : 'Checkmate! You win';
      sub = whiteLost ? 'Good fight. Want a rematch?' : 'You beat Nannos at ${lv.name} level (≈${lv.elo}).';
      fx.flash('CHECKMATE', color: whiteLost ? C.ink : C.success);
      fx.shake();
      says = whiteLost ? 'Checkmate! I win!' : 'Checkmate… you beat me!';
      hub.game('chess', whiteLost ? GameMoment.nannosWins : GameMoment.playerWins);
    } else {
      o = Outcome.draw;
      title = 'Draw';
      sub = g.in_stalemate
          ? 'Stalemate: no legal moves, but no check.'
          : g.in_threefold_repetition
              ? 'Same position three times.'
              : g.insufficient_material
                  ? 'Not enough pieces left to mate.'
                  : '50 moves without a capture or pawn move.';
      says = 'It\'s a draw. Respect.';
      hub.game('chess', GameMoment.draw);
    }
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return true;
    Sound.play(o == Outcome.win ? Sfx.win : (o == Outcome.lose ? Sfx.lose : Sfx.draw));
    fx.showResult(GameResult(o, title, sub));
    GameStats.record('chess', widget.level, o);
    return true;
  }

  void _resign() {
    if (over || uci.isEmpty) return;
    over = true;
    hub.game('chess', GameMoment.nannosWins);
    setState(() => says = 'You resigned. GG!');
    Sound.play(Sfx.lose);
    fx.showResult(const GameResult(Outcome.lose, 'You resigned', 'Nannos takes this one. Try again?'));
    GameStats.record('chess', widget.level, Outcome.lose);
  }

  Future<void> _hint() async {
    if (!_yourTurn) return;
    setState(() {
      busy = true;
      says = 'Psst… let me look for you.';
    });
    hub.express(Expression.thinking);
    final m = await compute(hintMove, <String, Object>{'moves': List<String>.from(uci)});
    if (!mounted) return;
    setState(() {
      busy = false;
      if (m.isNotEmpty) {
        hintFrom = m.substring(0, 2);
        hintTo = m.substring(2, 4);
        selected = hintFrom;
        says = 'Try the glowing ${_names[g.get(hintFrom!)!.type.name]}.';
      }
    });
    Sound.play(Sfx.pop);
    hub.express(Expression.wink, hold: const Duration(milliseconds: 1200));
  }

  void _undo() {
    if (busy || over || uci.length < 2) return;
    g.undo_move();
    g.undo_move();
    uci.removeRange(uci.length - 2, uci.length);
    san.removeRange(san.length - 2, san.length);
    setState(() {
      selected = lastFrom = lastTo = hintFrom = hintTo = null;
      anim = null;
      says = 'Fine, take it back. I saw nothing.';
    });
    Sound.play(Sfx.flip);
    hub.express(Expression.wink, hold: const Duration(milliseconds: 1200));
  }

  void _newGame() {
    fx.clearResult();
    setState(() {
      g = ch.Chess();
      uci.clear();
      san.clear();
      selected = lastFrom = lastTo = hintFrom = hintTo = sparkSq = null;
      anim = null;
      busy = thinking = over = false;
      evalWhite = 0;
      says = 'New game. You play white!';
    });
    Sound.play(Sfx.pop);
    hub.game('chess', GameMoment.start);
  }

  Widget _piece(ch.Piece p, double s) {
    final w = p.color == ch.Color.WHITE;
    return switch (p.type.name) {
      'p' => w ? cv.WhitePawn(size: s) : cv.BlackPawn(size: s),
      'n' => w ? cv.WhiteKnight(size: s) : cv.BlackKnight(size: s),
      'b' => w ? cv.WhiteBishop(size: s) : cv.BlackBishop(size: s),
      'r' => w ? cv.WhiteRook(size: s) : cv.BlackRook(size: s),
      'q' => w ? cv.WhiteQueen(size: s) : cv.BlackQueen(size: s),
      _ => w ? cv.WhiteKing(size: s) : cv.BlackKing(size: s),
    };
  }

  /// Pieces of [color] missing from the board (i.e. captured by the other side).
  List<ch.Piece> _lost(ch.Color color) {
    final count = <String, int>{};
    for (final sq in ch.Chess.SQUARES.keys) {
      final p = g.get(sq);
      if (p != null && p.color == color) count[p.type.name] = (count[p.type.name] ?? 0) + 1;
    }
    return [
      for (final t in const ['q', 'r', 'b', 'n', 'p'])
        for (var i = 0; i < (_start[t]! - (count[t] ?? 0)).clamp(0, 9); i++) ch.Piece(_pt(t), color),
    ];
  }

  int _material(List<ch.Piece> ps) => ps.fold(0, (a, p) => a + _worth[p.type.name]!);

  Widget _tray(String who, List<ch.Piece> taken, int lead, bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: active ? C.butter : C.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: active ? C.ink : C.line, width: active ? 2 : 1),
      ),
      child: Row(children: [
        Text(who, style: const TextStyle(fontWeight: FontWeight.w800)),
        if (active && thinking) ...[
          const SizedBox(width: 8),
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2.2, color: C.ink)),
        ],
        const SizedBox(width: 10),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(children: [
              for (var i = 0; i < taken.length; i++)
                Align(widthFactor: 0.62, child: TweenAnimationBuilder<double>(
                  key: ValueKey('${taken[i].type.name}$i${taken.length}'),
                  tween: Tween(begin: i == taken.length - 1 ? 0 : 1, end: 1),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  builder: (_, t, c) => Transform.scale(scale: t, child: c),
                  child: _piece(taken[i], 24),
                )),
            ]),
          ),
        ),
        if (lead > 0) Text('+$lead', style: const TextStyle(fontWeight: FontWeight.w800, color: C.success)),
      ]),
    );
  }

  Widget _evalBar() {
    final v = evalWhite.clamp(-800, 800) / 800;
    final label = evalWhite.abs() < 60
        ? 'Even game'
        : evalWhite.abs() > 20000
            ? (evalWhite > 0 ? 'You have a mate!' : 'Nannos sees a mate')
            : evalWhite > 0
                ? (evalWhite > 300 ? 'You\'re winning' : 'You\'re a bit better')
                : (evalWhite < -300 ? 'Nannos is winning' : 'Nannos is a bit better');
    return Row(children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 8,
            child: Stack(children: [
              Container(color: C.ink),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                widthFactor: (0.5 + v / 2).clamp(0.03, 0.97),
                child: Container(color: C.mint),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.muted)),
    ]);
  }

  String? _kingInCheck() {
    if (!g.in_check) return null;
    for (final sq in ch.Chess.SQUARES.keys) {
      final p = g.get(sq);
      if (p != null && p.type == ch.PieceType.KING && p.color == g.turn) return sq;
    }
    return null;
  }

  Offset _offsetOf(String sq, double s) => Offset(_files.indexOf(sq[0]) * s, (8 - int.parse(sq[1])) * s);

  Widget _board() {
    final targets = selected == null ? <String>{} : _legalFrom(selected!).map((m) => m['to'] as String).toSet();
    final checkSq = _kingInCheck();
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.ink, width: 2.5),
          boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: LayoutBuilder(builder: (context, box) {
            final s = box.maxWidth / 8;
            return Stack(children: [
              for (var i = 0; i < 64; i++) _square(i, s, targets, checkSq),
              if (anim != null)
                TweenAnimationBuilder<Offset>(
                  key: ValueKey(anim!.id),
                  tween: Tween(begin: _offsetOf(anim!.from, s), end: _offsetOf(anim!.to, s)),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeInOutCubic,
                  onEnd: () {
                    final cap = anim?.capture ?? false;
                    setState(() => anim = null);
                    _landed(cap);
                  },
                  builder: (_, o, child) => Positioned(left: o.dx, top: o.dy, width: s, height: s, child: child!),
                  child: IgnorePointer(child: Center(child: Transform.scale(scale: 1.08, child: _piece(anim!.piece, s * 0.9)))),
                ),
              if (sparkSq != null)
                Positioned(
                  left: _offsetOf(sparkSq!, s).dx - s * 0.5,
                  top: _offsetOf(sparkSq!, s).dy - s * 0.5,
                  width: s * 2,
                  height: s * 2,
                  child: Sparkle(key: ValueKey(sparkId), color: C.coral, count: 12),
                ),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _square(int i, double s, Set<String> targets, String? checkSq) {
    final rank = 8 - i ~/ 8;
    final file = _files[i % 8];
    final sq = '$file$rank';
    final dark = (i ~/ 8 + i % 8).isOdd;
    final p = (anim != null && anim!.to == sq) ? null : g.get(sq);
    final last = sq == lastFrom || sq == lastTo;
    final base = dark ? const Color(0xFFB79CFF) : const Color(0xFFF3EDFF);
    final mine = p != null && p.color == ch.Color.WHITE && _yourTurn;
    Widget pieceW = p == null ? const SizedBox() : _piece(p, s * 0.9);
    if (mine) {
      pieceW = Draggable<String>(
        data: sq,
        onDragStarted: () {
          HapticFeedback.selectionClick();
          setState(() => selected = sq);
        },
        feedback: Transform.translate(offset: Offset(-s * 0.15, -s * 0.5), child: _piece(p, s * 1.25)),
        childWhenDragging: Opacity(opacity: 0.25, child: _piece(p, s * 0.9)),
        child: AnimatedScale(scale: selected == sq ? 1.12 : 1, duration: const Duration(milliseconds: 160), child: pieceW),
      );
    }
    return Positioned(
      left: (i % 8) * s,
      top: (i ~/ 8) * s,
      width: s,
      height: s,
      child: DragTarget<String>(
        onWillAcceptWithDetails: (d) => d.data != sq,
        onAcceptWithDetails: (d) => _tryMove(d.data, sq, animate: false),
        builder: (context, cand, _) => Semantics(
          button: true,
          label: '$sq ${p == null ? 'empty' : '${p.color == ch.Color.WHITE ? 'white' : 'black'} ${_names[p.type.name]}'}',
          child: GestureDetector(
            onTap: () => _tap(sq),
            child: Container(
              color: base,
              child: Stack(alignment: Alignment.center, children: [
                if (last) Container(color: const Color(0xFFFFE08A).withValues(alpha: 0.85)),
                if (sq == selected) Container(color: C.butter),
                if (cand.isNotEmpty) Container(color: C.mint.withValues(alpha: 0.7)),
                if (sq == checkSq) const Positioned.fill(child: Pulse(color: C.danger, radius: 0)),
                if (sq == hintFrom || sq == hintTo) const Positioned.fill(child: Pulse(color: C.glow, radius: 0)),
                pieceW,
                if (targets.contains(sq))
                  IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutBack,
                      builder: (_, t, c) => Transform.scale(scale: t, child: c),
                      child: Container(
                        width: p == null ? s * 0.3 : s * 0.92,
                        height: p == null ? s * 0.3 : s * 0.92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p == null ? C.ink.withValues(alpha: 0.28) : null,
                          border: p == null ? null : Border.all(color: C.coralDeep.withValues(alpha: 0.7), width: 4),
                        ),
                      ),
                    ),
                  ),
                if (i % 8 == 0) Positioned(left: 3, top: 2, child: Text('$rank', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: C.ink.withValues(alpha: 0.5)))),
                if (i ~/ 8 == 7) Positioned(right: 3, bottom: 1, child: Text(file, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: C.ink.withValues(alpha: 0.5)))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _moveList() {
    if (san.isEmpty) return const SizedBox(height: 34, child: Center(child: Text('Moves will appear here', style: TextStyle(color: C.muted))));
    return SizedBox(
      height: 34,
      child: ListView.separated(
        controller: moveScroll,
        scrollDirection: Axis.horizontal,
        itemCount: (san.length + 1) ~/ 2,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final latest = i == (san.length + 1) ~/ 2 - 1;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: latest ? C.lilac : C.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
            child: Text('${i + 1}. ${san[i * 2]}${i * 2 + 1 < san.length ? '  ${san[i * 2 + 1]}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final whiteLost = _lost(ch.Color.WHITE), blackLost = _lost(ch.Color.BLACK);
    final lead = _material(blackLost) - _material(whiteLost);
    return GameScaffold(
      title: 'Chess',
      says: says,
      levelName: '${lv.name} · ${lv.elo}',
      fx: fx,
      onAgain: _newGame,
      header: Column(children: [
        _tray('Nannos', whiteLost, -lead, !over && g.turn == ch.Color.BLACK),
        const SizedBox(height: 8),
        _evalBar(),
      ]),
      footer: Column(children: [
        _tray('You', blackLost, lead, _yourTurn),
        const SizedBox(height: 10),
        _moveList(),
      ]),
      board: _board(),
      controls: [
        OutlinedButton.icon(onPressed: _yourTurn && uci.length >= 2 ? _undo : null, icon: const Icon(Icons.undo_rounded), label: const Text('Undo')),
        OutlinedButton.icon(onPressed: _yourTurn ? _hint : null, icon: const Icon(Icons.lightbulb_rounded), label: const Text('Hint')),
        OutlinedButton.icon(onPressed: !over && uci.isNotEmpty ? _resign : null, icon: const Icon(Icons.flag_rounded), label: const Text('Resign')),
        FilledButton.icon(onPressed: _newGame, icon: const Icon(Icons.refresh_rounded), label: const Text('New game')),
      ],
    );
  }
}
