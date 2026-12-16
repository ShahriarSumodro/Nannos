import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import '../services/protocol.dart';
import '../services/session.dart';
import '../widgets/nannos_3d.dart';
import 'device_pair.dart';
import 'moods.dart';
import 'shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 18 ? 'Good afternoon' : 'Good evening');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final hub = context.watch<DeviceHub>();
    final shell = context.findAncestorStateOfType<AppShellState>();
    final name = s.user?.name.split(' ').first;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text(name == null ? _greeting() : '${_greeting()}, $name', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(hub.deviceName, style: display(34)),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF1DC), Color(0xFFF3E8FF)]),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: C.line),
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    child: Nannos3D(config: hub.looks, expression: hub.expression, height: 300),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _StatusRow(hub: hub),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                _Tile('Play a game', 'Chess, checkers & more', Icons.sports_esports_rounded, C.lilac, () => shell?.go(1)),
                _Tile('Focus', 'Pomodoro with Nannos', Icons.timer_rounded, C.butter, () => shell?.go(2)),
                _Tile('Moods', 'Make Nannos react', Icons.emoji_emotions_rounded, C.mint,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MoodsScreen()))),
                _Tile('Pet Nannos', 'Say hi', Icons.pan_tool_alt_rounded, C.blush, () => hub.express(Expression.love, hold: const Duration(seconds: 2))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.hub});
  final DeviceHub hub;
  @override
  Widget build(BuildContext context) {
    final connected = hub.connected;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_rounded, color: connected ? C.success : C.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connected ? 'Connected' : switch (hub.state) { LinkState.connecting => 'Connecting…', LinkState.disconnected => 'Disconnected', _ => 'No Nannos paired' },
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  connected ? 'Battery ${hub.battery ?? '–'}%${hub.charging ? ' · charging' : ''}' : 'Games still work on your phone',
                  style: const TextStyle(color: C.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          if (!connected)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
              onPressed: () => hub.state == LinkState.disconnected && hub.hasPairedBefore
                  ? hub.reconnect()
                  : Navigator.push(context, MaterialPageRoute(builder: (_) => const DevicePairScreen())),
              child: Text(hub.state == LinkState.disconnected && hub.hasPairedBefore ? 'Reconnect' : 'Add Nannos'),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.title, this.sub, this.icon, this.color, this.onTap);
  final String title, sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Panel(
      color: color,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 28),
          const Spacer(),
          Text(title, style: display(18, weight: FontWeight.w700)),
          Text(sub, style: TextStyle(color: C.ink.withValues(alpha: 0.7), fontSize: 12.5)),
        ],
      ),
    );
  }
}
