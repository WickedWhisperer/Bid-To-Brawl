import 'dart:math' as math;

import 'package:bid_to_brawl/core/theme.dart';
import 'package:flutter/material.dart';

const List<Offset> ladderBaseIslandCenters = [
  Offset(0.115, 0.56),
  Offset(0.335, 0.43),
  Offset(0.555, 0.55),
  Offset(0.885, 0.38),
];
const Offset ladderBaseGateCenter = Offset(0.720, 0.45);

class LadderMapSky extends StatelessWidget {
  const LadderMapSky({required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) => CustomPaint(
      painter: LadderSkyPainter(phase: animation.value),
      child: const SizedBox.expand(),
    ),
  );
}

class LadderSkyPainter extends CustomPainter {
  LadderSkyPainter({required this.phase});
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1F6FB2),
            Color(0xFF4EB7FF),
            Color(0xFF8CD6E8),
            Color(0xFF284375),
          ],
          stops: [0.0, 0.36, 0.68, 1.0],
        ).createShader(rect),
    );

    final sunPos = Offset(size.width * 0.24, size.height * 0.22);
    canvas.drawCircle(
      sunPos,
      size.shortestSide * 0.34,
      Paint()
        ..shader =
            const RadialGradient(
              colors: [
                Color(0x66FFE47A),
                Color(0x00FFE47A),
              ],
            ).createShader(
              Rect.fromCircle(center: sunPos, radius: size.shortestSide * 0.34),
            ),
    );

    final cloudPaint = Paint()..color = const Color(0x40FFFFFF);
    final drift = math.sin(phase * math.pi * 2) * 18.0;
    for (var i = 0; i < 6; i++) {
      final cx =
          size.width * ((i * 0.19 + 0.08) % 1.0) +
          (i.isEven ? drift : -drift * 0.7);
      final cy = size.height * (0.20 + (i % 3) * 0.19);
      final rw = 64.0 + (i % 3) * 26.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: rw * 2, height: 24),
          const Radius.circular(18),
        ),
        cloudPaint,
      );
      canvas.drawCircle(Offset(cx - rw * 0.28, cy - 8), 20, cloudPaint);
      canvas.drawCircle(Offset(cx + rw * 0.18, cy - 10), 24, cloudPaint);
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x000A1620), AppPalette.headerTealBot],
          stops: [0.64, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(LadderSkyPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class LadderMapPainter extends CustomPainter {
  LadderMapPainter({
    required this.cleared,
    required this.hasAllKeys,
    required this.centers,
    required this.gateCenter,
  });

  final Set<int> cleared;
  final bool hasAllKeys;
  final List<Offset> centers;
  final Offset gateCenter;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = [
      for (final c in centers) Offset(size.width * c.dx, size.height * c.dy),
    ];
    final gate = Offset(
      size.width * gateCenter.dx,
      size.height * gateCenter.dy,
    );

    _drawTrail(canvas, pts[0], pts[1], -34, cleared.contains(0));
    _drawTrail(canvas, pts[1], pts[2], -30, cleared.contains(1));
    _drawTrail(canvas, pts[2], gate, -26, cleared.contains(2));
    _drawTrail(canvas, gate, pts[3], -22, hasAllKeys);

    _drawIsland(
      canvas,
      pts[0] + const Offset(0, 26),
      rx: 66,
      ry: 16,
      depth: 42,
      topColor: const Color(0xFF4CD15D),
      rimColor: const Color(0xFF288E3C),
      rockColor: const Color(0xFF8C6239),
      rockDark: const Color(0xFF5A3D22),
    );
    _drawIsland(
      canvas,
      pts[1] + const Offset(0, 26),
      rx: 68,
      ry: 16,
      depth: 46,
      topColor: const Color(0xFF4FD8C6),
      rimColor: const Color(0xFF1E8D9E),
      rockColor: const Color(0xFF4D6B82),
      rockDark: const Color(0xFF2B4154),
      waterfall: true,
    );
    _drawIsland(
      canvas,
      pts[2] + const Offset(0, 26),
      rx: 68,
      ry: 16,
      depth: 48,
      topColor: const Color(0xFFE07D3F),
      rimColor: const Color(0xFFA04318),
      rockColor: const Color(0xFF4A3D4F),
      rockDark: const Color(0xFF2A2130),
    );
    _drawIsland(
      canvas,
      pts[3] + const Offset(0, 32),
      rx: 80,
      ry: 18,
      depth: 58,
      topColor: const Color(0xFF9C4BE8),
      rimColor: const Color(0xFF5C2199),
      rockColor: const Color(0xFF2E2242),
      rockDark: const Color(0xFF171026),
      bossGlow: hasAllKeys,
    );
  }

  void _drawTrail(
    Canvas canvas,
    Offset start,
    Offset end,
    double archLift,
    bool lit,
  ) {
    final mid = Offset(
      (start.dx + end.dx) / 2,
      (start.dy + end.dy) / 2 + archLift,
    );
    final path = Path()
      ..moveTo(start.dx, start.dy + 12)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy + 12);
    final metrics = path.computeMetrics();
    final outline = Paint()..color = AppPalette.ink.withValues(alpha: 0.72);
    final dot = Paint()
      ..color = lit ? AppPalette.goldBright : const Color(0xFFB5C7E6);
    for (final metric in metrics) {
      for (var d = 0.0; d < metric.length; d += 18) {
        final t = metric.getTangentForOffset(d);
        if (t != null) {
          canvas.drawCircle(t.position, 5.2, outline);
          canvas.drawCircle(t.position, 3.2, dot);
        }
      }
    }
  }

  void _drawIsland(
    Canvas canvas,
    Offset c, {
    required double rx,
    required double ry,
    required double depth,
    required Color topColor,
    required Color rimColor,
    required Color rockColor,
    required Color rockDark,
    bool waterfall = false,
    bool bossGlow = false,
  }) {
    if (bossGlow) {
      canvas.drawCircle(
        c,
        rx * 1.15,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppPalette.elSpecial.withValues(alpha: 0.42),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: rx * 1.15)),
      );
    }

    final rockPath = Path()
      ..moveTo(c.dx - rx * 0.92, c.dy + 2)
      ..lineTo(c.dx - rx * 0.58, c.dy + depth * 0.72)
      ..lineTo(c.dx - rx * 0.16, c.dy + depth)
      ..lineTo(c.dx + rx * 0.12, c.dy + depth * 0.80)
      ..lineTo(c.dx + rx * 0.42, c.dy + depth * 0.94)
      ..lineTo(c.dx + rx * 0.76, c.dy + depth * 0.55)
      ..lineTo(c.dx + rx * 0.92, c.dy + 2)
      ..close();

    final shadeRight = Path()
      ..moveTo(c.dx + rx * 0.02, c.dy + 2)
      ..lineTo(c.dx - rx * 0.16, c.dy + depth)
      ..lineTo(c.dx + rx * 0.12, c.dy + depth * 0.80)
      ..lineTo(c.dx + rx * 0.42, c.dy + depth * 0.94)
      ..lineTo(c.dx + rx * 0.76, c.dy + depth * 0.55)
      ..lineTo(c.dx + rx * 0.92, c.dy + 2)
      ..close();

    final inkStroke = Paint()
      ..color = AppPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(rockPath, Paint()..color = rockColor);
    canvas.drawPath(shadeRight, Paint()..color = rockDark);
    canvas.drawPath(rockPath, inkStroke);

    if (waterfall) {
      final stream = RRect.fromRectAndRadius(
        Rect.fromLTWH(c.dx - 7, c.dy + 4, 14, depth * 0.92),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        stream,
        Paint()..color = const Color(0xBB4EB7FF),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(c.dx - 2, c.dy + 4, 4, depth * 0.85),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xCCFFFFFF),
      );
    }

    final rimRect = Rect.fromCenter(
      center: c + const Offset(0, 5),
      width: rx * 2,
      height: ry * 2.1,
    );
    canvas.drawOval(rimRect, Paint()..color = rimColor);
    canvas.drawOval(rimRect, inkStroke);

    final topRect = Rect.fromCenter(
      center: c,
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(topRect, Paint()..color = topColor);
    canvas.drawOval(topRect, inkStroke);

    canvas.drawOval(
      Rect.fromCenter(
        center: c - const Offset(0, 2.5),
        width: rx * 1.48,
        height: ry * 0.9,
      ),
      Paint()..color = const Color(0x40FFFFFF),
    );
  }

  @override
  bool shouldRepaint(LadderMapPainter oldDelegate) =>
      oldDelegate.cleared != cleared ||
      oldDelegate.hasAllKeys != hasAllKeys ||
      oldDelegate.centers != centers;
}
