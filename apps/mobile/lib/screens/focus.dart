import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import '../widgets/face_painter.dart';

/// Pomodoro timer. Nannos goes into "focus" mode and cheers at break time.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});
  @override
  State<FocusScreen> createState() => _S();
}

class _S extends State<FocusScreen> {
  int work = 25, rest = 5;
  int left = 25 * 60;
  bool running = false, onBreak = false;
  int sessionsToday = 0;
  Timer? _t;
  DeviceHub get hub => context.read<DeviceHub>();

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (mounted) setState(() => sessionsToday = p.getString('pomoDay') == today ? (p.getInt('pomoCount') ?? 0) : 0);
    });
  }

  void _start() {
    setState(() => running = true);
    hub.pomodoro(onBreak ? 'break' : (left == (onBreak ? rest : work) * 60 ? 'start' : 'resume'), seconds: left);
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _pause() {
    _t?.cancel();
    setState(() => running = false);
    hub.pomodoro('pause');
  }

  void _reset() {
    _t?.cancel();
    setState(() {
      running = false;
      onBreak = false;
      left = work * 60;
    });
    hub.pomodoro('stop');
  }

  Future<void> _tick() async {
    if (left > 1) {
      setState(() => left--);
      return;
    }
    _t?.cancel();
    HapticFeedback.heavyImpact();
    if (!onBreak) {
      final p = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      sessionsToday++;
      await p.setString('pomoDay', today);
      await p.setInt('pomoCount', sessionsToday);
    }
    setState(() {
      onBreak = !onBreak;
      left = (onBreak ? rest : work) * 60;
      running = false;
    });
    hub.pomodoro(onBreak ? 'break' : 'stop');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(onBreak ? 'Session done! Take a $rest-minute break.' : 'Break over. Ready for another round?')));
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<DeviceHub>();
    final total = (onBreak ? rest : work) * 60;
    final mm = (left ~/ 60).toString().padLeft(2, '0');
    final ss = (left % 60).toString().padLeft(2, '0');
    return Scaffold(
      backgroundColor: onBreak ? const Color(0xFFDDF6EA) : const Color(0xFFFFF1D6),
      appBar: AppBar(title: const Text('Focus'), backgroundColor: Colors.transparent),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: 1 - left / total,
                      strokeWidth: 12,
                      strokeCap: StrokeCap.round,
                      backgroundColor: C.ink.withValues(alpha: 0.08),
                      color: onBreak ? C.success : C.coral,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: h.looks.bodyColor, shape: BoxShape.circle),
                    child: NannosFace(expression: h.expression, style: h.looks.eyeStyle, color: h.looks.eyeColor, size: 150),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            Text('$mm:$ss', textAlign: TextAlign.center, style: display(72).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            Text(onBreak ? 'Break time — stretch, sip, smile' : (running ? 'Deep work. Nannos is focusing with you.' : 'Ready when you are'),
                textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 16)),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              OutlinedButton(onPressed: _reset, child: const Text('Reset')),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: running ? _pause : _start,
                icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                label: Text(running ? 'Pause' : 'Start'),
              ),
            ]),
            const SizedBox(height: 28),
            Panel(
              child: Column(children: [
                _Stepper(label: 'Focus length', value: work, unit: 'min', min: 5, max: 90, step: 5, enabled: !running, onChanged: (v) => setState(() {
                  work = v;
                  if (!onBreak) left = v * 60;
                })),
                const Divider(height: 20),
                _Stepper(label: 'Break length', value: rest, unit: 'min', min: 1, max: 30, step: 1, enabled: !running, onChanged: (v) => setState(() {
                  rest = v;
                  if (onBreak) left = v * 60;
                })),
                const Divider(height: 20),
                Row(children: [
                  const Expanded(child: Text('Sessions today', style: TextStyle(fontWeight: FontWeight.w600))),
                  Text('$sessionsToday', style: display(22)),
                ]),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.unit, required this.min, required this.max, required this.step, required this.enabled, required this.onChanged});
  final String label, unit;
  final int value, min, max, step;
  final bool enabled;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      IconButton(tooltip: 'Less', onPressed: enabled && value > min ? () => onChanged(value - step) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
      SizedBox(width: 64, child: Text('$value $unit', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
      IconButton(tooltip: 'More', onPressed: enabled && value < max ? () => onChanged(value + step) : null, icon: const Icon(Icons.add_circle_outline_rounded)),
    ]);
  }
}
