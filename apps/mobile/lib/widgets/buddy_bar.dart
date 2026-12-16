import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import 'face_painter.dart';

/// Nannos' presence during games: its face, a speech bubble and the link status.
class BuddyBar extends StatelessWidget {
  const BuddyBar({super.key, required this.says});
  final String says;

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<DeviceHub>();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
      decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(28)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: hub.looks.bodyColor, shape: BoxShape.circle),
            child: NannosFace(expression: hub.expression, style: hub.looks.eyeStyle, color: hub.looks.eyeColor, size: 64),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(says, key: ValueKey(says), style: display(18, weight: FontWeight.w700, color: C.cream), maxLines: 2),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: hub.connected ? C.mint : C.cream.withValues(alpha: 0.35), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      hub.connected ? '${hub.deviceName} is watching your screen' : 'Playing on screen · pair a Nannos in Me',
                      style: TextStyle(color: C.cream.withValues(alpha: 0.65), fontSize: 12.5, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared layout for every game.
class GameScaffold extends StatelessWidget {
  const GameScaffold({super.key, required this.title, required this.says, required this.board, required this.controls, this.levels, this.level = 0, this.onLevel});
  final String title, says;
  final Widget board;
  final List<Widget> controls;
  final List<String>? levels;
  final int level;
  final ValueChanged<int>? onLevel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 28),
              child: Column(
                children: [
                  BuddyBar(says: says),
                  if (levels != null) ...[
                    const SizedBox(height: 12),
                    SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: [for (var i = 0; i < levels!.length; i++) ButtonSegment(value: i, label: Text(levels![i]))],
                      selected: {level},
                      onSelectionChanged: (s) => onLevel?.call(s.first),
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.butter : C.paper),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: board)),
                  const SizedBox(height: 16),
                  Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: controls),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
