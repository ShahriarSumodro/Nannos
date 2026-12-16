import 'package:flutter/material.dart';
import '../models/nannos_config.dart';
import '../services/protocol.dart';
import 'face_painter.dart';

/// 2D Nannos (head + body). Used offline and while the 3D view loads.
class NannosFlat extends StatelessWidget {
  const NannosFlat({super.key, required this.config, this.expression = Expression.idle, this.width = 200});
  final NannosConfig config;
  final Expression expression;
  final double width;

  @override
  Widget build(BuildContext context) {
    final w = width;
    final body = config.bodyColor;
    final hasOutfit = config['outfit'] != 'none';
    return SizedBox(
      width: w,
      height: w * 1.05,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: w * 0.62,
            child: Container(
              width: w * 0.62,
              height: w * 0.4,
              decoration: BoxDecoration(
                color: hasOutfit ? config.outfitColor : body,
                borderRadius: BorderRadius.circular(w * 0.16),
              ),
            ),
          ),
          Positioned(
            top: w * 0.02,
            child: Container(
              width: w,
              height: w * 0.78,
              decoration: BoxDecoration(
                color: body,
                borderRadius: BorderRadius.circular(w * 0.2),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 12))],
              ),
              alignment: Alignment.center,
              child: Container(
                padding: EdgeInsets.all(w * 0.02),
                decoration: const BoxDecoration(color: Color(0xFF141219), shape: BoxShape.circle),
                child: NannosFace(expression: expression, style: config.eyeStyle, color: config.eyeColor, size: w * 0.58),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
