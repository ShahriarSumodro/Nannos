import 'package:flutter/material.dart';
import '../models/nannos_config.dart';
import '../services/protocol.dart';
import 'nannos_3d_impl_mobile.dart' if (dart.library.js_interop) 'nannos_3d_impl_web.dart' as impl;

/// Interactive 3D Nannos (the same three.js model as the website, via /embed/nannos).
/// Falls back to the 2D Nannos while loading or when offline.
class Nannos3D extends StatelessWidget {
  const Nannos3D({super.key, required this.config, this.expression = Expression.idle, this.height = 300});
  final NannosConfig config;
  final Expression expression;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(height: height, child: impl.Nannos3DView(config: config, expression: expression, height: height));
}
