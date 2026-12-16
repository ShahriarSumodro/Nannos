import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../widgets/nannos_3d.dart';

const _steps = ['requested', 'confirmed', 'printing', 'assembling', 'shipped', 'delivered'];
const _labels = {
  'requested': 'Request received',
  'confirmed': 'Confirmed',
  'printing': 'Printing parts',
  'assembling': 'Assembling & testing',
  'shipped': 'Shipped',
  'delivered': 'Delivered',
  'cancelled': 'Cancelled',
};

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OS();
}

class _OS extends State<OrdersScreen> {
  late Future<List<Order>> _f = context.read<Session>().api.orders();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: RefreshIndicator(
        onRefresh: () async {
          final f = context.read<Session>().api.orders();
          setState(() => _f = f);
          await f;
        },
        child: FutureBuilder<List<Order>>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: C.coral));
            if (snap.hasError) return ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}'))]);
            final orders = snap.data!;
            if (orders.isEmpty) {
              return ListView(padding: const EdgeInsets.all(24), children: const [
                SizedBox(height: 60),
                Icon(Icons.inventory_2_outlined, size: 56, color: C.muted),
                SizedBox(height: 12),
                Text('No orders yet', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                Text('Design your Nannos on the website and send an order request.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final o = orders[i];
                return Panel(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(id: o.id))),
                  child: Row(children: [
                    CircleAvatar(backgroundColor: o.config.bodyColor, child: Icon(Icons.smart_toy_rounded, color: o.config.eyeColor)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o.code, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${_date(o.createdAt)} · ${o.config.describe()}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
                      ]),
                    ),
                    _StatusChip(o.status),
                  ]),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'requested' => C.butter,
      'confirmed' => C.sky,
      'printing' || 'assembling' => C.lilac,
      'shipped' || 'delivered' => C.mint,
      _ => C.line,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(status, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.id});
  final String id;
  @override
  State<OrderDetailScreen> createState() => _ODS();
}

class _ODS extends State<OrderDetailScreen> {
  late final _f = context.read<Session>().api.order(widget.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
      body: FutureBuilder(
        future: _f,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: C.coral));
          if (snap.hasError) return Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}'));
          final (o, events) = snap.data!;
          final reached = _steps.indexOf(o.status);
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text(o.code, style: display(30)),
            Text('Placed ${_date(o.createdAt)} · ${o.quantity} × Nannos · \$${o.total}', style: const TextStyle(color: C.muted)),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Container(color: const Color(0xFFFFF1DC), child: Nannos3D(config: o.config, height: 260)),
            ),
            const SizedBox(height: 14),
            Panel(
              child: o.status == 'cancelled'
                  ? const Text('This order was cancelled.', style: TextStyle(fontWeight: FontWeight.w700))
                  : Column(children: [
                      for (var i = 0; i < _steps.length; i++)
                        _Step(
                          label: _labels[_steps[i]]!,
                          done: i <= reached,
                          current: i == reached,
                          last: i == _steps.length - 1,
                          note: events
                              .where((e) => e['status'] == _steps[i])
                              .map((e) => _date(DateTime.fromMillisecondsSinceEpoch(e['createdAt'] as int)))
                              .lastOrNull,
                        ),
                    ]),
            ),
            if (o.tracking != null) ...[
              const SizedBox(height: 12),
              Panel(
                child: Row(children: [
                  const Icon(Icons.local_shipping_rounded),
                  const SizedBox(width: 10),
                  Text('Tracking: ${o.tracking}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ],
          ]);
        },
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.done, required this.current, required this.last, this.note});
  final String label;
  final bool done, current, last;
  final String? note;
  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: done ? C.success : C.paper,
              shape: BoxShape.circle,
              border: Border.all(color: done ? C.success : C.line, width: 2),
              boxShadow: current ? [BoxShadow(color: C.success.withValues(alpha: 0.3), spreadRadius: 4)] : null,
            ),
            child: done ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
          ),
          if (!last) Expanded(child: Container(width: 2, color: done ? C.success : C.line)),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3, bottom: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: done ? C.ink : C.muted)),
              if (note != null) Text(note!, style: const TextStyle(color: C.muted, fontSize: 13)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class LinkedDevicesScreen extends StatefulWidget {
  const LinkedDevicesScreen({super.key});
  @override
  State<LinkedDevicesScreen> createState() => _LD();
}

class _LD extends State<LinkedDevicesScreen> {
  late Future<List<DeviceRecord>> _f = context.read<Session>().api.devices();
  @override
  Widget build(BuildContext context) {
    final api = context.read<Session>().api;
    return Scaffold(
      appBar: AppBar(title: const Text('Linked devices')),
      body: FutureBuilder<List<DeviceRecord>>(
        future: _f,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: C.coral));
          if (snap.hasError) return Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}'));
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No Nannos linked yet. Pair one from Me → My Nannos.', textAlign: TextAlign.center)));
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            for (final d in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: d.config?.bodyColor ?? C.sand, child: const Icon(Icons.smart_toy_rounded)),
                    title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${d.serial} · firmware ${d.firmware ?? '–'}'),
                    trailing: IconButton(
                      tooltip: 'Unlink',
                      icon: const Icon(Icons.link_off_rounded),
                      onPressed: () async {
                        await api.removeDevice(d.id);
                        setState(() => _f = api.devices());
                      },
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
