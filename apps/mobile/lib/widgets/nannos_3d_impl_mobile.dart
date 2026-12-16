import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/env.dart';
import '../models/nannos_config.dart';
import '../services/protocol.dart';
import 'nannos_flat.dart';

class Nannos3DView extends StatefulWidget {
  const Nannos3DView({super.key, required this.config, required this.expression, required this.height});
  final NannosConfig config;
  final Expression expression;
  final double height;
  @override
  State<Nannos3DView> createState() => _State();
}

class _State extends State<Nannos3DView> {
  late final WebViewController _c;
  bool _loaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          setState(() => _loaded = true);
          _push();
        }),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) setState(() => _failed = true);
        },
        onNavigationRequest: (r) => r.url.startsWith(Env.apiBase) ? NavigationDecision.navigate : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse('${Env.apiBase}/embed/nannos?${widget.config.query}'));
  }

  void _push() {
    _c.runJavaScript("window.nannos && window.nannos.setExpression('${widget.expression.name}')");
  }

  @override
  void didUpdateWidget(Nannos3DView old) {
    super.didUpdateWidget(old);
    if (!_loaded) return;
    if (old.expression != widget.expression) _push();
    if (old.config.query != widget.config.query) {
      _c.runJavaScript('window.nannos && window.nannos.setConfig(${_json(widget.config.values)})');
    }
  }

  String _json(Map<String, String> m) => '{${m.entries.map((e) => '"${e.key}":"${e.value}"').join(',')}}';

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (!_failed) Opacity(opacity: _loaded ? 1 : 0, child: WebViewWidget(controller: _c)),
        if (!_loaded || _failed)
          NannosFlat(config: widget.config, expression: widget.expression, width: widget.height * 0.62),
      ],
    );
  }
}
