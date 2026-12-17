import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import 'face_painter.dart';
import 'fx.dart';
import 'sfx.dart';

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

/// Shared layout for every game: Nannos on top, the board with its effects layer, then controls.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.title,
    required this.says,
    required this.board,
    required this.fx,
    required this.onAgain,
    this.levelName,
    this.controls = const [],
    this.header,
    this.footer,
    this.maxBoardWidth = 480,
  });
  final String title, says;
  final String? levelName;
  final Widget board;
  final FxController fx;
  final VoidCallback onAgain;
  final List<Widget> controls;
  final Widget? header, footer;
  final double maxBoardWidth;

  @override
  Widget build(BuildContext context) {
    void changeLevel() => Navigator.maybePop(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (levelName != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ActionChip(
                avatar: const Icon(Icons.tune_rounded, size: 16),
                label: Text(levelName!),
                onPressed: changeLevel,
                backgroundColor: C.butter,
                side: const BorderSide(color: C.ink, width: 1.5),
                shape: const StadiumBorder(),
              ),
            ),
          ValueListenableBuilder(
            valueListenable: Sound.muted,
            builder: (_, muted, __) => IconButton(
              tooltip: muted ? 'Sound off' : 'Sound on',
              onPressed: Sound.toggle,
              icon: Icon(muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 28),
              child: Column(
                children: [
                  BuddyBar(says: says),
                  const SizedBox(height: 12),
                  if (header != null) ...[
                    Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxBoardWidth), child: header!)),
                    const SizedBox(height: 10),
                  ],
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxBoardWidth),
                      child: FxLayer(fx: fx, onAgain: onAgain, onChangeLevel: changeLevel, child: board),
                    ),
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: 10),
                    Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxBoardWidth), child: footer!)),
                  ],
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

/// A small score pill: "You 2 · Nannos 1".
class ScoreLine extends StatelessWidget {
  const ScoreLine({super.key, required this.you, required this.nannos, this.youLabel = 'You', this.nannosLabel = 'Nannos', this.yourTurn});
  final int you, nannos;
  final String youLabel, nannosLabel;
  final bool? yourTurn;

  @override
  Widget build(BuildContext context) {
    Widget side(String label, int v, Color c, bool active) => Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: active ? c : C.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: active ? C.ink : C.line, width: active ? 2 : 1),
            ),
            child: Row(children: [
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Text('$v', key: ValueKey(v), style: display(22)),
              ),
            ]),
          ),
        );
    return Row(children: [
      side(youLabel, you, C.mint, yourTurn == true),
      const SizedBox(width: 10),
      side(nannosLabel, nannos, C.lilac, yourTurn == false),
    ]);
  }
}
