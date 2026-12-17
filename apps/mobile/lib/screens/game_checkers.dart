import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/checkers.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class CheckersScreen extends StatefulWidget {
  const CheckersScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Expert'];
  @override
  State<CheckersScreen> createState() => _S();
}

class _Slide {
  _Slide(this.path, this.piece, this.ghosts, this.id);
  final List<int> path;
  final int piece, id;
  final List<(int, int)> ghosts; // captured (square, piece), fading out
}

class _S extends State<CheckersScreen> {
  var g = Checkers();
  final fx = FxController();
  int? selected;
  var busy = false;
  var over = false;
  var says = 'You play coral. Captures are mandatory!';
  int? lastFrom, lastTo;
  _Slide? slide;
  var slideId = 0;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('checkers', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  List<CheckersMove> get _mine => g.moves(1);
  int _count(int who) => g.b.where((p) => Checkers.owner(p) == who).length;

  void _tap(int sq) {
    if (busy || over) return;
    if (Checkers.owner(g.b[sq]) == 1) {
      if (_mine.any((m) => m.from == sq)) {
        HapticFeedback.selectionClick();
        Sound.play(Sfx.tap, volume: 0.3);
        setState(() => selected = sq);
      } else if (_mine.any((m) => m.captured.isNotEmpty)) {
        Sound.play(Sfx.error, volume: 0.35);
        fx.shake();
        setState(() => says = 'You must capture when you can! Look for the glow.');
      }
      return;
    }
    if (selected == null) return;
    final options = _mine.where((m) => m.from == selected && m.to == sq).toList();
    if (options.isEmpty) return;
    options.sort((a, b) => b.captured.length.compareTo(a.captured.length));
    _play(options.first);
  }

  Duration _slideTime(CheckersMove m) => Duration(milliseconds: 230 * (m.path.length - 1) + 40);

  /// Applies a move and animates it hop by hop. Returns true if the piece was crowned.
  Future<bool> _animate(CheckersMove m) async {
    final piece = g.b[m.from];
    final ghosts = [for (final c in m.captured) (c, g.b[c])];
    final crowned = g.apply(m);
    setState(() {
      selected = null;
      lastFrom = m.from;
      lastTo = m.to;
      slide = _Slide(m.path, piece, ghosts, ++slideId);
    });
    for (var i = 1; i < m.path.length; i++) {
      await Future.delayed(const Duration(milliseconds: 230));
      if (!mounted) return crowned;
      if (m.captured.isNotEmpty) {
        Sound.play(Sfx.capture);
        HapticFeedback.mediumImpact();
      } else {
        Sound.play(Sfx.move);
        HapticFeedback.lightImpact();
      }
    }
    await Future.delayed(const Duration(milliseconds: 40));
    if (!mounted) return crowned;
    setState(() => slide = null);
    if (crowned) {
      Sound.play(Sfx.match);
      fx.flash('KING!', color: C.butter);
    }
    return crowned;
  }

  Future<void> _play(CheckersMove m) async {
    busy = true;
    final crowned = await _animate(m);
    if (!mounted || _end(2)) return;
    if (m.captured.length >= 2) fx.flash('×${m.captured.length} JUMP', color: C.coralDeep);
    if (m.captured.length >= 2 || crowned) {
      hub.game('checkers', GameMoment.playerGreatMove);
      setState(() => says = crowned ? 'A king?! Show-off.' : 'A double jump! Ouch.');
    } else if (m.captured.isNotEmpty) {
      hub.game('checkers', GameMoment.playerCaptured);
      setState(() => says = 'Hey, that was my piece!');
    } else {
      hub.game('checkers', GameMoment.nannosThinking);
      setState(() => says = 'Let me think…');
    }
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    final reply = await Future(() => g.bestMove(widget.level));
    if (!mounted) return;
    final nCrowned = await _animate(reply);
    if (!mounted) return;
    busy = false;
    if (_end(1)) return;
    if (reply.captured.length > 1) fx.flash('×${reply.captured.length} JUMP', color: C.ink);
    if (reply.captured.isNotEmpty) {
      hub.game('checkers', GameMoment.nannosCaptured);
      setState(() => says = reply.captured.length > 1 ? 'Double jump! Hehe.' : 'Gotcha!');
    } else if (nCrowned) {
      hub.game('checkers', GameMoment.nannosCaptured);
      setState(() => says = 'Crown me! Now I go backwards too.');
    } else {
      hub.game('checkers', GameMoment.playerTurn);
      setState(() => says = _mine.any((x) => x.captured.isNotEmpty) ? 'You have a capture. Must take it!' : 'Your move.');
    }
  }

  bool _end(int toMove) {
    final w = g.winner(toMove);
    if (w == null) return false;
    over = true;
    busy = false;
    final o = w == 1 ? Outcome.win : Outcome.lose;
    setState(() => says = w == 1 ? 'No moves left… you win!' : 'I win! Good game.');
    hub.game('checkers', w == 1 ? GameMoment.playerWins : GameMoment.nannosWins);
    GameStats.record('checkers', widget.level, o);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : Sfx.lose);
      fx.showResult(GameResult(o, o == Outcome.win ? 'You win!' : 'Nannos wins', 'Pieces left: you ${_count(1)} · Nannos ${_count(2)}'));
    });
    return true;
  }

  void _reset() {
    fx.clearResult();
    setState(() {
      g = Checkers();
      selected = null;
      over = false;
      busy = false;
      slide = null;
      lastFrom = lastTo = null;
      says = 'New game. You start!';
    });
    Sound.play(Sfx.pop);
    hub.game('checkers', GameMoment.start);
  }

  Widget _man(int p, double s, {bool ring = false, bool sel = false}) {
    final mine = Checkers.owner(p) == 1;
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: mine ? [const Color(0xFFFF9C83), C.coral] : [const Color(0xFF4A3F6B), C.ink],
        ),
        border: Border.all(color: sel ? C.mint : (ring ? Colors.white : Colors.black26), width: sel ? 3.5 : 2),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 3))],
      ),
      child: Checkers.isKing(p) ? Icon(Icons.star_rounded, color: C.butter, size: s * 0.55) : null,
    );
  }

  Offset _pos(int sq, double s) => Offset((sq % 8) * s, (sq ~/ 8) * s);

  Offset _along(List<int> path, double t, double s) {
    final segs = path.length - 1;
    final x = (t * segs).clamp(0.0, segs - 0.0001).toDouble();
    final i = x.floor();
    final f = x - i;
    final a = _pos(path[i], s), b = _pos(path[i + 1], s);
    final hop = path.length > 2 || (path[0] - path[1]).abs() > 9 ? -s * 0.25 * (1 - (2 * f - 1) * (2 * f - 1)) : 0.0;
    return Offset.lerp(a, b, Curves.easeInOut.transform(f))! + Offset(0, hop);
  }

  @override
  Widget build(BuildContext context) {
    final mine = busy || over ? <CheckersMove>[] : _mine;
    final targets = selected == null ? <int>{} : mine.where((m) => m.from == selected).map((m) => m.to).toSet();
    final movable = mine.map((m) => m.from).toSet();
    final mustCapture = mine.any((m) => m.captured.isNotEmpty);
    return GameScaffold(
      title: 'Checkers',
      says: says,
      levelName: CheckersScreen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      header: ScoreLine(you: 12 - _count(2), nannos: 12 - _count(1), youLabel: 'You captured', nannosLabel: 'Nannos captured', yourTurn: over ? null : !busy),
      board: AspectRatio(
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
              final hidden = slide == null ? -1 : slide!.path.last;
              return Stack(children: [
                for (var sq = 0; sq < 64; sq++)
                  Positioned(
                    left: _pos(sq, s).dx,
                    top: _pos(sq, s).dy,
                    width: s,
                    height: s,
                    child: GestureDetector(
                      onTap: () => _tap(sq),
                      child: Container(
                        color: sq == lastFrom || sq == lastTo
                            ? const Color(0xFFE9C46A)
                            : ((sq ~/ 8 + sq % 8).isOdd ? const Color(0xFF8D6E63) : const Color(0xFFF3E3C7)),
                        child: Stack(alignment: Alignment.center, children: [
                          if (mustCapture && movable.contains(sq)) const Positioned.fill(child: Pulse(color: C.glow, radius: 0)),
                          if (targets.contains(sq))
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              builder: (_, t, c) => Transform.scale(scale: t, child: c),
                              child: Container(width: s * 0.32, height: s * 0.32, decoration: const BoxDecoration(color: C.mint, shape: BoxShape.circle)),
                            ),
                          if (g.b[sq] != 0 && sq != hidden)
                            AnimatedScale(
                              scale: selected == sq ? 1.1 : 1,
                              duration: const Duration(milliseconds: 150),
                              child: _man(g.b[sq], s * 0.78, ring: movable.contains(sq), sel: selected == sq),
                            ),
                        ]),
                      ),
                    ),
                  ),
                if (slide != null) ...[
                  for (final (sq, p) in slide!.ghosts)
                    Positioned(
                      left: _pos(sq, s).dx - s / 2,
                      top: _pos(sq, s).dy - s / 2,
                      width: s * 2,
                      height: s * 2,
                      child: IgnorePointer(
                        child: Stack(alignment: Alignment.center, children: [
                          TweenAnimationBuilder<double>(
                            key: ValueKey('g${slide!.id}-$sq'),
                            tween: Tween(begin: 1, end: 0),
                            duration: _slideTime(CheckersMove(slide!.path, const [])),
                            curve: Curves.easeIn,
                            builder: (_, t, c) => Opacity(opacity: t, child: Transform.scale(scale: 1 + (1 - t) * 0.4, child: c)),
                            child: _man(p, s * 0.78),
                          ),
                          Sparkle(key: ValueKey('s${slide!.id}-$sq'), color: C.butter, count: 12),
                        ]),
                      ),
                    ),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(slide!.id),
                    tween: Tween(begin: 0, end: 1),
                    duration: _slideTime(CheckersMove(slide!.path, const [])) - const Duration(milliseconds: 40),
                    builder: (_, t, child) {
                      final o = _along(slide!.path, t, s);
                      return Positioned(left: o.dx, top: o.dy, width: s, height: s, child: child!);
                    },
                    child: IgnorePointer(child: Center(child: Transform.scale(scale: 1.1, child: _man(slide!.piece, s * 0.78)))),
                  ),
                ],
              ]);
            }),
          ),
        ),
      ),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New game'))],
    );
  }
}
