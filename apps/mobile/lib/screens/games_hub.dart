import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../games/catalog.dart';
import '../widgets/sfx.dart';
import 'game_lobby.dart';

class GamesHub extends StatelessWidget {
  const GamesHub({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = <String>[];
    for (final g in games) {
      if (!categories.contains(g.category)) categories.add(g.category);
    }
    var index = 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Games')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text('${games.length} games. Nannos watches your screen and reacts to every move. No Nannos? You can still play.',
              style: const TextStyle(color: C.muted, fontSize: 15)),
          for (final cat in categories) ...[
            const SizedBox(height: 20),
            Text(cat, style: display(20, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final g in games.where((g) => g.category == cat)) ...[
              _GameTile(game: g, delay: index++),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.game, required this.delay});
  final GameInfo game;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + delay * 60),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * 24), child: child)),
      child: Panel(
        color: game.color,
        padding: const EdgeInsets.all(18),
        onTap: () {
          Sound.play(Sfx.tap, volume: 0.35);
          Navigator.push(context, MaterialPageRoute(builder: (_) => GameLobby(game: game)));
        },
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: C.paper.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(18)),
            child: Icon(game.icon, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(game.title, style: display(21, weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(game.tagline, style: TextStyle(color: C.ink.withValues(alpha: 0.7))),
              const SizedBox(height: 6),
              Text('${game.levels.length} levels', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded),
        ]),
      ),
    );
  }
}
