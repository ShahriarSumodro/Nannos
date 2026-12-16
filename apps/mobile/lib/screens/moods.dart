import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import '../services/protocol.dart';
import '../widgets/face_painter.dart';

/// Tap a mood to show it on Nannos (and on the real device when paired).
class MoodsScreen extends StatelessWidget {
  const MoodsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final hub = context.watch<DeviceHub>();
    return Scaffold(
      appBar: AppBar(title: const Text('Moods')),
      body: GridView.count(
        padding: const EdgeInsets.all(20),
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        children: [
          for (final e in Expression.values)
            Panel(
              padding: const EdgeInsets.all(10),
              color: hub.expression == e ? C.butter : C.paper,
              onTap: () => hub.express(e, hold: const Duration(seconds: 4)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                NannosFace(expression: e, style: hub.looks.eyeStyle, color: hub.looks.eyeColor, size: 64),
                const SizedBox(height: 6),
                Text(e == Expression.lookDown ? 'Watching' : '${e.name[0].toUpperCase()}${e.name.substring(1)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ]),
            ),
        ],
      ),
    );
  }
}
