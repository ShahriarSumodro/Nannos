import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/catalog.dart';
import '../services/device_hub.dart';
import '../services/game_stats.dart';
import '../services/protocol.dart';
import '../widgets/face_painter.dart';
import '../widgets/sfx.dart';

/// Shown before every game: what it is, how to play, and the level picker.
class GameLobby extends StatefulWidget {
  const GameLobby({super.key, required this.game});
  final GameInfo game;
  @override
  State<GameLobby> createState() => _GameLobbyState();
}

class _GameLobbyState extends State<GameLobby> with SingleTickerProviderStateMixin {
  late int level = widget.game.defaultLevel;
  final records = <int, (int, int, int)>{};
  final bests = <int, int>{};
  late final float = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  GameInfo get g => widget.game;

  @override
  void initState() {
    super.initState();
    GameStats.lastLevel(g.id).then((l) {
      if (l != null && l < g.levels.length && mounted) setState(() => level = l);
    });
    _loadStats();
  }

  @override
  void dispose() {
    float.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    for (var i = 0; i < g.levels.length; i++) {
      records[i] = await GameStats.get(g.id, i);
      if (g.scoreBased) bests[i] = await GameStats.best(g.id, i);
    }
    if (mounted) setState(() {});
  }

  Expression _moodFor(int l) => const [Expression.happy, Expression.wink, Expression.thinking, Expression.smug][min(l, 3)];

  void _pick(int i) {
    if (i == level) return;
    HapticFeedback.selectionClick();
    Sound.play(Sfx.tap, volume: 0.35);
    setState(() => level = i);
    context.read<DeviceHub>().express(_moodFor(i), hold: const Duration(milliseconds: 1200));
  }

  Future<void> _play() async {
    HapticFeedback.mediumImpact();
    Sound.play(Sfx.pop);
    await GameStats.setLastLevel(g.id, level);
    if (!mounted) return;
    await Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, __, ___) => g.build(level),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
        ),
      ),
    );
    _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<DeviceHub>();
    final lv = g.levels[level];
    return Scaffold(
      appBar: AppBar(title: Text(g.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          // Hero
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: g.color,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: C.ink, width: 2),
              boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: C.paper.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(99)),
                    child: Text(g.category, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 10),
                  Text(g.title, style: display(32)),
                  const SizedBox(height: 6),
                  Text(g.tagline, style: TextStyle(color: C.ink.withValues(alpha: 0.75), fontSize: 15)),
                ]),
              ),
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: float,
                builder: (_, child) => Transform.translate(offset: Offset(0, sin(float.value * pi) * -6), child: child),
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: hub.looks.bodyColor, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 2)),
                    child: NannosFace(expression: hub.expression, style: hub.looks.eyeStyle, color: hub.looks.eyeColor, size: 74),
                  ),
                  const SizedBox(height: 8),
                  Icon(g.icon, size: 26),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          Text('How to play', style: display(20, weight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (var i = 0; i < g.rules.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
                  child: Text('${i + 1}', style: const TextStyle(color: C.cream, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(g.rules[i], style: const TextStyle(fontSize: 15, height: 1.35))),
              ]),
            ),
          const SizedBox(height: 14),
          Text('Pick your level', style: display(20, weight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (var i = 0; i < g.levels.length; i++) ...[
            _LevelCard(
              level: g.levels[i],
              index: i,
              selected: i == level,
              accent: g.color,
              stats: g.scoreBased
                  ? (bests[i] ?? 0) > 0
                      ? 'Best ${bests[i]}'
                      : null
                  : _record(records[i]),
              onTap: () => _pick(i),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 70),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: SizedBox(
          height: 58,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(textStyle: display(19, weight: FontWeight.w700, color: C.cream), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            onPressed: _play,
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text('Play · ${lv.badge ?? lv.name}', key: ValueKey(level)),
            ),
          ),
        ),
      ),
    );
  }

  String? _record((int, int, int)? r) {
    if (r == null) return null;
    final (w, l, d) = r;
    if (w + l + d == 0) return null;
    return 'W $w · L $l${d > 0 ? ' · D $d' : ''}';
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level, required this.index, required this.selected, required this.accent, required this.onTap, this.stats});
  final GameLevel level;
  final int index;
  final bool selected;
  final Color accent;
  final String? stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${level.name}${level.badge != null ? ', rating ${level.badge}' : ''}. ${level.blurb}',
      child: AnimatedScale(
        scale: selected ? 1.0 : 0.98,
        duration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.55) : C.paper,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? C.ink : C.line, width: selected ? 2.5 : 1),
            boxShadow: selected ? const [BoxShadow(color: C.ink, offset: Offset(0, 4))] : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Container(
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: selected ? C.ink : C.sand, borderRadius: BorderRadius.circular(16)),
                    child: level.badge != null
                        ? Text(level.badge!, style: display(16, color: selected ? C.cream : C.ink))
                        : Row(mainAxisSize: MainAxisSize.min, children: [
                            for (var s = 0; s < 4; s++)
                              Container(
                                width: 6,
                                height: 10.0 + s * 6,
                                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                decoration: BoxDecoration(
                                  color: s <= index ? (selected ? C.butter : C.ink) : (selected ? C.cream.withValues(alpha: 0.25) : C.line),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                          ]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(child: Text(level.name, style: display(19, weight: FontWeight.w700))),
                        if (stats != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: C.paper.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(99), border: Border.all(color: C.line)),
                            child: Text(stats!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 3),
                      Text(level.blurb, style: TextStyle(color: C.ink.withValues(alpha: 0.7), fontSize: 13.5, height: 1.3)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: selected
                        ? const Icon(Icons.check_circle_rounded, key: ValueKey(1), size: 26)
                        : Icon(Icons.radio_button_unchecked_rounded, key: const ValueKey(0), size: 26, color: C.ink.withValues(alpha: 0.3)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
