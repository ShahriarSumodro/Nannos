import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/env.dart';
import '../core/theme.dart';
import '../services/device_hub.dart';
import '../services/session.dart';
import 'auth.dart';
import 'device_pair.dart';
import 'device_settings.dart';
import 'orders.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final hub = context.watch<DeviceHub>();
    final u = s.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Panel(
            color: C.ink,
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: C.coral,
                child: Text(u == null ? '?' : u.name.characters.first.toUpperCase(), style: display(24, color: C.ink)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u?.name ?? 'Guest', style: display(22, weight: FontWeight.w700, color: C.cream)),
                  Text(u?.email ?? 'Sign in to see your orders and devices', style: TextStyle(color: C.cream.withValues(alpha: 0.65))),
                ]),
              ),
            ]),
          ),
          if (u == null) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen(popOnSuccess: true))),
              child: const Text('Sign in or create account'),
            ),
          ],
          const _Header('My Nannos'),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(
                leading: Icon(hub.connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_disabled_rounded, color: hub.connected ? C.success : C.muted),
                title: Text(hub.connected ? hub.deviceName : 'No Nannos connected', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(hub.connected ? '${hub.serial ?? ''} · battery ${hub.battery ?? '–'}%' : 'Pair one over Bluetooth'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => hub.connected ? const DeviceSettingsScreen() : const DevicePairScreen()),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: const Text('Nannos settings'),
                subtitle: const Text('Looks, brightness, sound, personality'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeviceSettingsScreen())),
              ),
            ]),
          ),
          if (u != null) ...[
            const _Header('Shop'),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.inventory_2_rounded),
                  title: const Text('My orders'),
                  subtitle: const Text('Track your Nannos from printing to delivery'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen())),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.devices_other_rounded),
                  title: const Text('Linked devices'),
                  subtitle: const Text('Nannos registered to your account'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LinkedDevicesScreen())),
                ),
              ]),
            ),
          ],
          const _Header('About'),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(children: [
              const ListTile(leading: Icon(Icons.info_outline_rounded), title: Text('App version'), trailing: Text(Env.appVersion)),
              if (u != null || s.guest) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: C.danger),
                  title: Text(u != null ? 'Sign out' : 'Leave guest mode', style: const TextStyle(color: C.danger, fontWeight: FontWeight.w700)),
                  onTap: () => context.read<Session>().logout(),
                ),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w800, color: C.muted)),
      );
}
