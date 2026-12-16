import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/nannos_config.dart';
import '../services/device_hub.dart';
import '../widgets/face_painter.dart';

class DeviceSettingsScreen extends StatelessWidget {
  const DeviceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<DeviceHub>();
    final looks = hub.looks;
    void setLook(String k, String v) => hub.setLooks(NannosConfig({...looks.values, k: v}));

    return Scaffold(
      appBar: AppBar(title: Text(hub.deviceName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: looks.bodyColor, shape: BoxShape.circle),
              child: NannosFace(expression: hub.expression, style: looks.eyeStyle, color: looks.eyeColor, size: 130),
            ),
          ),
          const SizedBox(height: 16),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(hub.connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_disabled_rounded, color: hub.connected ? C.success : C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(hub.connected ? 'Connected · ${hub.serial ?? ''}' : 'Not connected — changes apply when it connects',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ]),
              if (hub.connected) ...[
                const SizedBox(height: 8),
                Text('Firmware ${hub.firmware ?? '–'} · Battery ${hub.battery ?? '–'}%${hub.charging ? ' (charging)' : ''}', style: const TextStyle(color: C.muted)),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextFormField(
                initialValue: hub.deviceName,
                decoration: const InputDecoration(labelText: 'Name'),
                onFieldSubmitted: (v) {
                  if (v.trim().isNotEmpty) hub.setLooks(looks, name: v.trim());
                },
              ),
              const SizedBox(height: 18),
              const Text('Shell colour', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _Swatches(list: bodyColors, value: looks['body'], onPick: (v) => setLook('body', v)),
              const SizedBox(height: 16),
              const Text('Eye glow', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _Swatches(list: eyeColors, value: looks['eyeColor'], onPick: (v) => setLook('eyeColor', v)),
              const SizedBox(height: 16),
              const Text('Eye style', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in eyeStyles)
                  ChoiceChip(label: Text(e.label), selected: looks['eyes'] == e.id, onSelected: (_) => setLook('eyes', e.id), selectedColor: C.butter),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(children: [
              _SliderRow(icon: Icons.light_mode_rounded, label: 'Brightness', value: hub.brightness, onChanged: (v) => hub.setSetting('brightness', v)),
              _SliderRow(icon: Icons.volume_up_rounded, label: 'Volume', value: hub.volume, onChanged: (v) => hub.setSetting('volume', v)),
              const Divider(height: 24),
              const Align(alignment: Alignment.centerLeft, child: Text('Personality', style: TextStyle(fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'calm', label: Text('Calm')),
                    ButtonSegment(value: 'cheeky', label: Text('Cheeky')),
                    ButtonSegment(value: 'chatty', label: Text('Chatty')),
                  ],
                  selected: {hub.personality},
                  onSelectionChanged: (s) => hub.setSetting('personality', s.first),
                ),
              ),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Night mode', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Dim and doze off from 23:00 to 07:00'),
                value: hub.nightMode,
                onChanged: (v) => hub.setSetting('night', v),
              ),
            ]),
          ),
          if (hub.connected) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                await hub.forget();
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.link_off_rounded),
              label: const Text('Disconnect & forget'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches({required this.list, required this.value, required this.onPick});
  final List<Swatch> list;
  final String value;
  final ValueChanged<String> onPick;
  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final s in list)
        Semantics(
          button: true,
          selected: s.id == value,
          label: s.label,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onPick(s.id),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: s.color,
                shape: BoxShape.circle,
                border: Border.all(color: s.id == value ? C.ink : C.line, width: s.id == value ? 3 : 1.5),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.icon, required this.label, required this.value, required this.onChanged});
  final IconData icon;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, color: C.muted),
      const SizedBox(width: 10),
      SizedBox(width: 86, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
      Expanded(child: Slider(value: value, onChanged: onChanged, activeColor: C.coral, label: '${(value * 100).round()}%')),
    ]);
  }
}
