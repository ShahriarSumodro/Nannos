import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../core/env.dart';
import '../models/nannos_config.dart';
import '../services/protocol.dart';

int _seq = 0;

/// Web preview: the 3D model in an iframe, driven with postMessage.
class Nannos3DView extends StatefulWidget {
  const Nannos3DView({super.key, required this.config, required this.expression, required this.height});
  final NannosConfig config;
  final Expression expression;
  final double height;
  @override
  State<Nannos3DView> createState() => _State();
}

class _State extends State<Nannos3DView> {
  late final String _type = 'nannos-3d-${_seq++}';
  late final web.HTMLIFrameElement _frame;

  @override
  void initState() {
    super.initState();
    _frame = web.HTMLIFrameElement()
      ..src = '${Env.apiBase}/embed/nannos?${widget.config.query}'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.background = 'transparent';
    _frame.onLoad.listen((_) => Future.delayed(const Duration(milliseconds: 600), _push));
    ui_web.platformViewRegistry.registerViewFactory(_type, (int _) => _frame);
  }

  void _post(Map<String, Object?> msg) {
    _frame.contentWindow?.postMessage(jsonEncode(msg).toJS, '*'.toJS);
  }

  void _push() => _post({'type': 'nannos', 'expression': widget.expression.name});

  @override
  void didUpdateWidget(Nannos3DView old) {
    super.didUpdateWidget(old);
    if (old.expression != widget.expression) _push();
    if (old.config.query != widget.config.query) _post({'type': 'nannos', 'config': widget.config.values});
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _type);
}
