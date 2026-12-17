import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/memory_match.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../services/protocol.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Expert'];
  @override
  State<MemoryScreen> createState() => _S();
}

const _symbols = [
  (Icons.star_rounded, C.butter),
  (Icons.favorite_rounded, C.blush),
  (Icons.bolt_rounded, C.sky),
  (Icons.pets_rounded, C.mint),
  (Icons.rocket_launch_rounded, C.lilac),
  (Icons.music_note_rounded, C.coral),
  (Icons.local_pizza_rounded, C.butter),
  (Icons.cake_rounded, C.blush),
  (Icons.wb_sunny_rounded, C.sky),
  (Icons.nightlight_round, C.lilac),
  (Icons.eco_rounded, C.mint),
  (Icons.sports_esports_rounded, C.coral),
];

const _symbolNames = ['star', 'heart', 'bolt', 'paw', 'rocket', 'music note', 'pizza', 'cake', 'sun', 'moon', 'leaf', 'game pad'];

class _S extends State<MemoryScreen> {
  final rnd = Random();
  final fx = FxController();
  late MemoryMatch g;
  final up = <int>{}; // face-up, not yet claimed
  var busy = false, over = false, yourTurn = true;
  var says = 'Find pairs! Match one and you go again.';
  var round = 0;
  int? sparkCard;
  var sparkId = 0;
  DeviceHub get hub => context.read<DeviceHub>();

  int get _pairs => const [8, 8, 10, 12][widget.level];
  double get _recall => const [0.3, 0.55, 0.8, 1.0][widget.level];
  int get _cols => 4;

  @override
  void initState() {
    super.initState();
    g = MemoryMatch(_pairs);
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('memory', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  void _flip(int i) {
    setState(() => up.add(i));
    Sound.play(Sfx.flip, volume: 0.45);
    g.see(i, _recall, rnd);
  }

  Future<bool> _resolve(int a, int b, int who) async {
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return false;
    if (g.cards[a] == g.cards[b]) {
      setState(() {
        g.claim(a, b, who);
        up.clear();
        sparkCard = b;
        sparkId++;
      });
      Sound.play(Sfx.match);
      HapticFeedback.mediumImpact();
      return true;
    }
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return false;
    Sound.play(Sfx.error, volume: 0.25);
    setState(up.clear);
    return false;
  }

  Future<void> _tap(int i) async {
    if (busy || over || !yourTurn || g.owner[i] != 0 || up.contains(i)) return;
    HapticFeedback.selectionClick();
    _flip(i);
    if (up.length < 2) {
      hub.express(Expression.lookDown);
      return;
    }
    busy = true;
    final [a, b] = up.toList();
    final hit = await _resolve(a, b, 1);
    if (!mounted) return;
    if (_end()) return;
    if (hit) {
      fx.flash('Pair!', color: C.success);
      hub.game('memory', GameMoment.playerCaptured);
      setState(() => says = 'Nice memory! Go again.');
      busy = false;
      return;
    }
    hub.game('memory', GameMoment.nannosThinking);
    setState(() {
      yourTurn = false;
      says = 'My turn. Let me remember…';
    });
    await _nannos();
  }

  Future<void> _nannos() async {
    while (mounted) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      final a = g.firstPick(rnd);
      _flip(a);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      final b = g.secondPick(a, rnd);
      final knew = g.memory.containsKey(b) && g.memory[b] == g.cards[a];
      _flip(b);
      final hit = await _resolve(a, b, 2);
      if (!mounted) return;
      if (_end()) return;
      if (!hit) break;
      hub.game('memory', GameMoment.nannosCaptured);
      fx.flash('Nannos pair', color: C.ink);
      setState(() => says = knew ? 'I remembered where that was!' : 'Lucky guess! Again!');
    }
    if (!mounted) return;
    busy = false;
    hub.game('memory', GameMoment.playerTurn);
    setState(() {
      yourTurn = true;
      says = 'Your turn. Did you watch closely?';
    });
  }

  bool _end() {
    if (!g.over) return false;
    over = true;
    busy = false;
    final a = g.score(1), n = g.score(2);
    final o = a > n ? Outcome.win : (n > a ? Outcome.lose : Outcome.draw);
    setState(() => says = switch (o) { Outcome.win => 'Your memory beats mine!', Outcome.lose => 'My memory chip wins!', Outcome.draw => 'A tie. Great minds…' });
    hub.game('memory', switch (o) { Outcome.win => GameMoment.playerWins, Outcome.lose => GameMoment.nannosWins, Outcome.draw => GameMoment.draw });
    GameStats.record('memory', widget.level, o);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : (o == Outcome.lose ? Sfx.lose : Sfx.draw));
      fx.showResult(GameResult(o, o == Outcome.win ? 'You win!' : (o == Outcome.lose ? 'Nannos wins' : 'Draw'), 'Pairs: you $a · Nannos $n'));
    });
    return true;
  }

  void _reset() {
    fx.clearResult();
    setState(() {
      g = MemoryMatch(_pairs);
      up.clear();
      busy = over = false;
      yourTurn = true;
      sparkCard = null;
      round++;
      says = 'Shuffled! You go first.';
    });
    Sound.play(Sfx.pop);
    hub.game('memory', GameMoment.start);
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Memory Match',
      says: says,
      levelName: MemoryScreen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      maxBoardWidth: 420,
      header: ScoreLine(you: g.score(1), nannos: g.score(2), yourTurn: over ? null : yourTurn),
      board: SizedBox(
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: _cols, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.92),
          itemCount: g.cards.length,
          itemBuilder: (_, i) {
            final faceUp = up.contains(i) || g.owner[i] != 0;
            final (icon, color) = _symbols[g.cards[i]];
            return Semantics(
              button: true,
              label: faceUp ? 'Card ${i + 1}, ${_symbolNames[g.cards[i]]}' : 'Card ${i + 1}, face down',
              child: GestureDetector(
                onTap: () => _tap(i),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('$round-$i'),
                      tween: Tween(begin: 0, end: faceUp ? 1 : 0),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeInOut,
                      builder: (_, v, __) {
                        final front = v > 0.5;
                        final claimed = g.owner[i];
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0015)
                            ..rotateY(v * pi),
                          child: front
                              ? Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.rotationY(pi),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    decoration: BoxDecoration(
                                      color: claimed == 0 ? C.paper : (claimed == 1 ? C.blush : C.lilac),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: C.ink, width: 2),
                                    ),
                                    child: Stack(children: [
                                      Center(
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                          child: Icon(icon, size: 30, color: C.ink),
                                        ),
                                      ),
                                      if (claimed != 0)
                                        Positioned(
                                          right: 5,
                                          bottom: 4,
                                          child: Icon(claimed == 1 ? Icons.person_rounded : Icons.smart_toy_rounded, size: 14, color: C.ink.withValues(alpha: 0.6)),
                                        ),
                                    ]),
                                  ),
                                )
                              : Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.coral, C.coralDeep]),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: C.ink, width: 2),
                                    boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 3))],
                                  ),
                                  child: Center(child: Icon(Icons.blur_on_rounded, color: C.cream.withValues(alpha: 0.7), size: 26)),
                                ),
                        );
                      },
                    ),
                  ),
                  if (sparkCard != null && g.owner[i] != 0 && g.cards[i] == g.cards[sparkCard!])
                    Positioned(left: -20, right: -20, top: -20, bottom: -20, child: Sparkle(key: ValueKey('$sparkId-$i'), color: color)),
                ]),
              ),
            );
          },
        ),
      ),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.shuffle_rounded), label: const Text('Shuffle & restart'))],
    );
  }
}
