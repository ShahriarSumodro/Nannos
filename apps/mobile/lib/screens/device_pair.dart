import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import '../services/protocol.dart';
import '../services/session.dart';
import '../widgets/face_painter.dart';

/// Find a Nannos over Bluetooth, connect, confirm the code, and link it to the account.
class DevicePairScreen extends StatefulWidget {
  const DevicePairScreen({super.key});
  @override
  State<DevicePairScreen> createState() => _S();
}

class _S extends State<DevicePairScreen> {
  String? _error;
  bool _linking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _scan() async {
    setState(() => _error = null);
    final e = await context.read<DeviceHub>().scan();
    if (mounted && e != null) setState(() => _error = e);
  }

  Future<void> _connect(String id) async {
    final hub = context.read<DeviceHub>();
    final session = context.read<Session>();
    final e = await hub.connect(id);
    if (!mounted) return;
    if (e != null) return setState(() => _error = e);
    // Wait briefly for the device's hello (serial + pairing code).
    for (var i = 0; i < 20 && hub.serial == null; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Is this your Nannos?'),
        content: Text(hub.pairCode != null ? 'Your Nannos should be showing the code\n\n${hub.pairCode}' : 'Your Nannos should be smiling at you right now.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, that\'s it')),
        ],
      ),
    );
    if (ok != true) {
      await hub.forget();
      return;
    }
    if (session.signedIn && hub.serial != null) {
      setState(() => _linking = true);
      try {
        await session.api.registerDevice(serial: hub.serial!, name: hub.deviceName, firmware: hub.firmware, config: hub.looks);
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Paired, but not linked to your account: $e')));
      }
    }
    hub.express(Expression.love, hold: const Duration(seconds: 3));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<DeviceHub>();
    final scanning = hub.state == LinkState.scanning;
    final connecting = hub.state == LinkState.connecting || _linking;
    return Scaffold(
      appBar: AppBar(title: const Text('Add Nannos')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: hub.looks.bodyColor, shape: BoxShape.circle),
              child: NannosFace(expression: scanning ? Expression.thinking : Expression.happy, style: hub.looks.eyeStyle, color: hub.looks.eyeColor, size: 120),
            ),
          ),
          const SizedBox(height: 18),
          Text(scanning ? 'Looking for Nannos nearby…' : 'Nearby Nannos', textAlign: TextAlign.center, style: display(24, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Switch your Nannos on and keep it close to your phone.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
          const SizedBox(height: 20),
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: C.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
              child: Text(_error!, style: const TextStyle(color: C.danger, fontWeight: FontWeight.w600)),
            ),
          if (scanning || connecting) const LinearProgressIndicator(color: C.coral, backgroundColor: C.line),
          for (final f in hub.found)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Panel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.smart_toy_rounded),
                  title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Signal ${f.rssi > -60 ? 'strong' : f.rssi > -80 ? 'good' : 'weak'}'),
                  trailing: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                    onPressed: connecting ? null : () => _connect(f.id),
                    child: const Text('Connect'),
                  ),
                ),
              ),
            ),
          if (!scanning && hub.found.isEmpty && _error == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('No Nannos found yet.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(onPressed: scanning ? null : _scan, icon: const Icon(Icons.refresh_rounded), label: const Text('Scan again')),
        ],
      ),
    );
  }
}
