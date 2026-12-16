import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../games/checkers.dart';
import '../services/device_hub.dart';
import '../widgets/buddy_bar.dart';

class CheckersScreen extends StatefulWidget {
  const CheckersScreen({super.key});
  @override
  State<CheckersScreen> createState() => _S();
}

class _S extends State<CheckersScreen> {
  var g = Checkers();
  var level = 1;
  int? selected;
  var busy = false;
  var over = false;
  var says = 'You play coral. Captures are mandatory!';
  int? lastFrom, lastTo;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => hub.game('checkers', GameMoment.start));
  }

  List<CheckersMove> get _mine => g.moves(1);

  void _tap(int sq) {
    if (busy || over) return;
    if (Checkers.owner(g.b[sq]) == 1) {
      if (_mine.any((m) => m.from == sq)) {
        HapticFeedback.selectionClick();
        setState(() => selected = sq);
      } else if (_mine.any((m) => m.captured.isNotEmpty)) {
        setState(() => says = 'You must capture when you can!');
      }
      return;
    }
    if (selected == null) return;
    final options = _mine.where((m) => m.from == selected && m.to == sq).toList();
    if (options.isEmpty) return;
    options.sort((a, b) => b.captured.length.compareTo(a.captured.length));
    _play(options.first);
  }

  Future<void> _play(CheckersMove m) async {
    HapticFeedback.lightImpact();
    final crowned = g.apply(m);
    setState(() {
      selected = null;
      lastFrom = m.from;
      lastTo = m.to;
    });
    if (_end(2)) return;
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
    busy = true;
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final reply = await Future(() => g.bestMove(level));
    if (!mounted) return;
    g.apply(reply);
    setState(() {
      lastFrom = reply.from;
      lastTo = reply.to;
    });
    busy = false;
    if (_end(1)) return;
    if (reply.captured.isNotEmpty) {
      hub.game('checkers', GameMoment.nannosCaptured);
      setState(() => says = reply.captured.length > 1 ? 'Double jump! Hehe.' : 'Gotcha!');
    } else {
      hub.game('checkers', GameMoment.playerTurn);
      setState(() => says = 'Your move.');
    }
  }

  bool _end(int toMove) {
    final w = g.winner(toMove);
    if (w == null) return false;
    over = true;
    setState(() => says = w == 1 ? 'No moves left… you win!' : 'I win! Good game.');
    hub.game('checkers', w == 1 ? GameMoment.playerWins : GameMoment.nannosWins);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final targets = selected == null ? <int>{} : _mine.where((m) => m.from == selected).map((m) => m.to).toSet();
    final movable = _mine.map((m) => m.from).toSet();
    return GameScaffold(
      title: 'Checkers',
      says: says,
      levels: const ['Easy', 'Medium', 'Hard'],
      level: level,
      onLevel: (l) => setState(() => level = l),
      board: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
            itemCount: 64,
            itemBuilder: (_, sq) {
              final dark = (sq ~/ 8 + sq % 8).isOdd;
              final p = g.b[sq];
              final hl = sq == lastFrom || sq == lastTo;
              return GestureDetector(
                onTap: () => _tap(sq),
                child: Container(
                  color: hl ? C.butter : (dark ? const Color(0xFF8D6E63) : const Color(0xFFF3E3C7)),
                  child: Stack(alignment: Alignment.center, children: [
                    if (targets.contains(sq)) Container(width: 16, height: 16, decoration: const BoxDecoration(color: C.mint, shape: BoxShape.circle)),
                    if (p != 0)
                      FractionallySizedBox(
                        widthFactor: 0.78,
                        heightFactor: 0.78,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Checkers.owner(p) == 1 ? C.coral : C.ink,
                            border: Border.all(
                              color: selected == sq ? C.mint : (movable.contains(sq) && !busy && !over ? Colors.white : Colors.black26),
                              width: selected == sq ? 3.5 : 2,
                            ),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 2))],
                          ),
                          child: Checkers.isKing(p) ? const Icon(Icons.star_rounded, color: C.butter, size: 20) : null,
                        ),
                      ),
                  ]),
                ),
              );
            },
          ),
        ),
      ),
      controls: [
        FilledButton.icon(
          onPressed: () {
            setState(() {
              g = Checkers();
              selected = null;
              over = false;
              busy = false;
              lastFrom = lastTo = null;
              says = 'New game. You start!';
            });
            hub.game('checkers', GameMoment.start);
          },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('New game'),
        ),
      ],
    );
  }
}
