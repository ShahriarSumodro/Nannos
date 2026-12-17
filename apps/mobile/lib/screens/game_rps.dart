import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/rps.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../services/protocol.dart';
import '../widgets/buddy_bar.dart';
import '../widgets/fx.dart';
import '../widgets/sfx.dart';

class RpsScreen extends StatefulWidget {
  const RpsScreen({super.key, required this.level});
  final int level;
  static const levels = ['Easy', 'Medium', 'Hard', 'Mind reader'];
  @override
  State<RpsScreen> createState() => _S();
}

const _throws = [
  ('Rock', Icons.sports_mma_rounded, C.butter),
  ('Paper', Icons.back_hand_rounded, C.sky),
  ('Scissors', Icons.content_cut_rounded, C.blush),
];
const _target = 3; // first to 3 wins the match

class _S extends State<RpsScreen> with SingleTickerProviderStateMixin {
  var rps = Rps();
  final fx = FxController();
  late final pump = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  var score = [0, 0];
  int? you, nannos;
  int? roundWinner; // 1 you, 2 Nannos, 0 tie
  var busy = false, over = false;
  var says = 'First to $_target wins. Pick your throw!';
  var countdown = '';
  var streak = 0;
  var revealId = 0;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('rps', GameMoment.start));
  }

  @override
  void dispose() {
    pump.dispose();
    fx.dispose();
    super.dispose();
  }

  Future<void> _throw(int mine) async {
    if (busy || over) return;
    busy = true;
    HapticFeedback.selectionClick();
    // Nannos commits before seeing your throw.
    final theirs = rps.next(widget.level);
    setState(() {
      you = nannos = null;
      roundWinner = null;
    });
    hub.express(Expression.thinking);
    for (final word in const ['Rock…', 'Paper…', 'Scissors…']) {
      setState(() => countdown = word);
      Sound.play(Sfx.tick);
      HapticFeedback.lightImpact();
      await pump.forward(from: 0);
      await pump.reverse();
      if (!mounted) return;
    }
    setState(() {
      countdown = 'SHOOT!';
      you = mine;
      nannos = theirs;
      revealId++;
    });
    Sound.play(Sfx.shoot);
    HapticFeedback.heavyImpact();
    rps.record(mine);
    final r = Rps.result(mine, theirs);
    await Future.delayed(const Duration(milliseconds: 380));
    if (!mounted) return;
    setState(() {
      roundWinner = r == 1 ? 1 : (r == -1 ? 2 : 0);
      if (r == 1) score[0]++;
      if (r == -1) score[1]++;
      if (r == 1) {
        streak = streak > 0 ? streak + 1 : 1;
      } else if (r == -1) {
        streak = streak < 0 ? streak - 1 : -1;
      }
    });
    if (r == 0) {
      Sound.play(Sfx.draw);
      hub.game('rps', GameMoment.draw);
      setState(() => says = 'Same! Great minds think alike.');
    } else if (r == 1) {
      Sound.play(Sfx.box);
      fx.flash(streak >= 3 ? '$streak in a row!' : 'Point!', color: C.success);
      hub.game('rps', GameMoment.playerWins);
      setState(() => says = '${_throws[mine].$1} beats ${_throws[theirs].$1.toLowerCase()}. Argh!');
    } else {
      Sound.play(Sfx.error, volume: 0.4);
      fx.shake();
      hub.game('rps', GameMoment.nannosWins);
      final read = widget.level >= 2 && rps.history.length > 3;
      setState(() => says = read ? 'I knew you\'d throw ${_throws[mine].$1.toLowerCase()}!' : '${_throws[theirs].$1} beats ${_throws[mine].$1.toLowerCase()}. Hehe.');
    }
    if (score[0] >= _target || score[1] >= _target) {
      _finish();
      return;
    }
    busy = false;
  }

  void _finish() {
    over = true;
    busy = false;
    final o = score[0] > score[1] ? Outcome.win : Outcome.lose;
    GameStats.record('rps', widget.level, o);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      Sound.play(o == Outcome.win ? Sfx.win : Sfx.lose);
      hub.game('rps', o == Outcome.win ? GameMoment.playerWins : GameMoment.nannosWins);
      setState(() => says = o == Outcome.win ? 'You win the match! Rematch?' : 'Match to Nannos! I can read you.');
      fx.showResult(GameResult(o, o == Outcome.win ? 'You win the match!' : 'Nannos wins the match', 'Final: you ${score[0]} · Nannos ${score[1]} · ${rps.history.length} throws'));
    });
  }

  void _reset() {
    fx.clearResult();
    setState(() {
      score = [0, 0];
      you = nannos = roundWinner = null;
      busy = over = false;
      countdown = '';
      streak = 0;
      says = 'New match. First to $_target!';
    });
    Sound.play(Sfx.pop);
    hub.game('rps', GameMoment.start);
  }

  Widget _hand(String who, int? t, bool winner, bool loser, bool flipped) {
    final (name, icon, color) = t == null ? ('', Icons.sports_mma_rounded, C.sand) : _throws[t];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: winner ? C.butter : C.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: winner ? C.ink : C.line, width: winner ? 2.5 : 1),
        boxShadow: winner ? [BoxShadow(color: C.butter.withValues(alpha: 0.8), blurRadius: 24, spreadRadius: 2)] : null,
      ),
      child: Column(children: [
        Text(who, style: const TextStyle(fontWeight: FontWeight.w800, color: C.muted)),
        const SizedBox(height: 8),
        SizedBox(
          height: 110,
          child: Stack(alignment: Alignment.center, children: [
            AnimatedBuilder(
              animation: pump,
              builder: (_, child) => Transform.translate(offset: Offset(0, (flipped ? 1 : -1) * pump.value * 18), child: child),
              child: t == null
                  ? Transform.rotate(angle: flipped ? pi : 0, child: Icon(icon, size: 72, color: C.ink.withValues(alpha: 0.35)))
                  : TweenAnimationBuilder<double>(
                      key: ValueKey('$revealId$who'),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) => Transform.scale(scale: 0.4 + 0.6 * v, child: child),
                      child: Shake(
                        trigger: loser ? revealId : 0,
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 2.5)),
                          child: Transform.rotate(angle: flipped ? pi : 0, child: Icon(icon, size: 56, color: C.ink)),
                        ),
                      ),
                    ),
            ),
            if (winner) Positioned.fill(child: Sparkle(key: ValueKey('w$revealId$who'), color: C.coral, count: 14)),
          ]),
        ),
        const SizedBox(height: 6),
        Text(name.isEmpty ? '…' : name, style: display(20)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Rock Paper Scissors',
      says: says,
      levelName: RpsScreen.levels[widget.level],
      fx: fx,
      onAgain: _reset,
      maxBoardWidth: 440,
      header: ScoreLine(you: score[0], nannos: score[1]),
      board: Column(children: [
        Row(children: [
          Expanded(child: _hand('Nannos', nannos, roundWinner == 2, roundWinner == 1, true)),
          const SizedBox(width: 10),
          Expanded(child: _hand('You', you, roundWinner == 1, roundWinner == 2, false)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Text(countdown, key: ValueKey(countdown), style: display(30, color: countdown == 'SHOOT!' ? C.coralDeep : C.ink)),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Throw ${_throws[i].$1}',
                child: Material(
                  color: busy || over ? C.sand : _throws[i].$3,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => _throw(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: C.ink, width: 2)),
                      child: Column(children: [
                        Icon(_throws[i].$2, size: 36, color: C.ink),
                        const SizedBox(height: 6),
                        Text(_throws[i].$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ]),
      controls: [FilledButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh_rounded), label: const Text('New match'))],
    );
  }
}
