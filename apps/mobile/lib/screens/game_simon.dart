import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../services/protocol.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class SimonScreen extends StatefulWidget {
  const SimonScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Expert'];
  @override
  State<SimonScreen> createState() => _S();
}

const _pads = [
  (C.coral, Icons.favorite_rounded, Expression.love),
  (C.mint, Icons.eco_rounded, Expression.happy),
  (C.sky, Icons.water_drop_rounded, Expression.surprised),
  (C.butter, Icons.wb_sunny_rounded, Expression.wink),
  (C.lilac, Icons.nightlight_round, Expression.sleepy),
  (C.blush, Icons.auto_awesome_rounded, Expression.smug),
];

enum _Phase { idle, showing, input, over }

class _S extends State<SimonScreen> {
  final rnd = Random();
  final fx = FxController();
  final seq = <int>[];
  var step = 0;
  var phase = _Phase.idle;
  int? lit;
  var best = 0;
  var says = 'Watch my pattern, then copy it. Tap Start!';
  DeviceHub get hub => context.read<DeviceHub>();

  int get _padCount => widget.level >= 2 ? 6 : 4;
  int get _stepMs => const [720, 540, 440, 330][widget.level];
  int get _round => seq.length;

  @override
  void initState() {
    super.initState();
    GameStats.best('simon', widget.level).then((b) => mounted ? setState(() => best = b) : null);
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('simon', GameMoment.start));
  }

  @override
  void dispose() {
    fx.dispose();
    super.dispose();
  }

  Future<void> _light(int p, int ms) async {
    setState(() => lit = p);
    Sound.play(Sfx.values[Sfx.pad0.index + p]);
    hub.express(_pads[p].$3, hold: Duration(milliseconds: ms));
    await Future.delayed(Duration(milliseconds: (ms * 0.7).round()));
    if (!mounted) return;
    setState(() => lit = null);
    await Future.delayed(Duration(milliseconds: (ms * 0.3).round()));
  }

  Future<void> _nextRound() async {
    seq.add(rnd.nextInt(_padCount));
    step = 0;
    setState(() {
      phase = _Phase.showing;
      says = _round == 1 ? 'Watch closely…' : 'Round $_round. Watch…';
    });
    hub.game('simon', GameMoment.nannosThinking);
    await Future.delayed(const Duration(milliseconds: 650));
    for (final p in seq) {
      if (!mounted || phase != _Phase.showing) return;
      await _light(p, _stepMs);
    }
    if (!mounted) return;
    hub.game('simon', GameMoment.playerTurn);
    setState(() {
      phase = _Phase.input;
      says = 'Your turn! ${seq.length} step${seq.length == 1 ? '' : 's'}.';
    });
  }

  Future<void> _tap(int p) async {
    if (phase != _Phase.input) return;
    HapticFeedback.lightImpact();
    if (p != seq[step]) {
      await _fail(p);
      return;
    }
    _light(p, 300);
    step++;
    if (step < seq.length) return;
    phase = _Phase.showing;
    final r = _round;
    await Future.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;
    if (r % 5 == 0) {
      fx.confetti();
      fx.flash('$r in a row!', color: C.success);
      Sound.play(Sfx.match);
    } else {
      fx.flash('Round $r!', color: C.success);
      Sound.play(Sfx.box);
    }
    hub.game('simon', GameMoment.playerGreatMove);
    setState(() => says = r >= best && best > 0 ? 'You\'re beating your record!' : 'Perfect! One more step…');
    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) await _nextRound();
  }

  Future<void> _fail(int p) async {
    setState(() {
      phase = _Phase.over;
      lit = p;
    });
    Sound.play(Sfx.error);
    HapticFeedback.heavyImpact();
    fx.shake();
    final reached = _round - 1;
    final record = await GameStats.submitBest('simon', widget.level, reached);
    // Replay the step that was expected.
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => lit = seq[step]);
    hub.game('simon', record ? GameMoment.playerWins : GameMoment.nannosWins);
    setState(() => says = 'Oops! It was this one.');
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      lit = null;
      if (record) best = reached;
    });
    final o = record ? Outcome.win : Outcome.lose;
    GameStats.record('simon', widget.level, o);
    Sound.play(record ? Sfx.win : Sfx.lose);
    fx.showResult(GameResult(
      o,
      record ? 'New record: $reached!' : 'You reached $reached',
      record ? 'Your best at this level. Nannos is impressed.' : 'Best at this level: $best. One more try?',
    ));
  }

  void _start() {
    fx.clearResult();
    seq.clear();
    step = 0;
    Sound.play(Sfx.pop);
    _nextRound();
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Nannos Says',
      says: says,
      levelName: SimonScreen.levels[widget.level],
      fx: fx,
      onAgain: _start,
      maxBoardWidth: 420,
      header: ScoreLine(you: max(0, _round - 1), nannos: best, youLabel: 'Round', nannosLabel: 'Best'),
      board: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: _padCount == 6 ? 1.25 : 1,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var p = 0; p < _padCount; p++)
            Semantics(
              button: true,
              label: 'Pad ${p + 1}',
              child: GestureDetector(
                onTapDown: (_) => _tap(p),
                child: AnimatedScale(
                  scale: lit == p ? 1.05 : 1,
                  duration: const Duration(milliseconds: 90),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    decoration: BoxDecoration(
                      color: lit == p ? Color.lerp(_pads[p].$1, Colors.white, 0.35) : Color.lerp(_pads[p].$1, C.cream, phase == _Phase.input ? 0.0 : 0.35),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: C.ink, width: lit == p ? 3.5 : 2),
                      boxShadow: lit == p
                          ? [BoxShadow(color: _pads[p].$1, blurRadius: 36, spreadRadius: 6)]
                          : const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
                    ),
                    child: Center(
                      child: Icon(_pads[p].$2, size: 46, color: C.ink.withValues(alpha: lit == p ? 1 : 0.55)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      controls: [
        FilledButton.icon(
          onPressed: phase == _Phase.idle || phase == _Phase.over ? _start : null,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(phase == _Phase.over ? 'Try again' : 'Start'),
        ),
      ],
    );
  }
}
