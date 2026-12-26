part of 'monster_actor.dart';

/// Sprite and fallback drawing helpers kept separate from actor state/motion.
extension _MonsterActorRendering on MonsterActor {
  void _drawSprite(Canvas c, ui.Image image, double fade) {
    const maxBox =
        212.0; // Sprite canvas; alpha bounds below define visible feet/head.
    final fit = math.min(maxBox / image.width, maxBox / image.height);
    final drawW = image.width * fit;
    final drawH = image.height * fit;
    final footInset = drawH * _footInsetRatio;

    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dst = Rect.fromLTWH(-drawW / 2, -drawH + footInset, drawW, drawH);

    // Base sprite
    c.drawImageRect(
      image,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, fade),
    );

    // Optional boss/elite tint (srcATop keeps transparency untouched)
    if (tintColor != null) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            tintColor!.withValues(alpha: 0.22 * fade),
            BlendMode.srcATop,
          ),
      );
    }

    // Dim non-active / untargetable units slightly
    if (isDimmed && !isTargetable && !isDefeated) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            const Color(0xFF0A1020).withValues(alpha: 0.36 * fade),
            BlendMode.srcATop,
          ),
      );
    }

    // Crisp silhouetted white hit flash
    if (flashStrength > 0.01) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            Colors.white.withValues(
              alpha: flashStrength.clamp(0.0, 1.0) * fade,
            ),
            BlendMode.srcATop,
          ),
      );
    }
  }

  void _drawFallbackSilhouette(Canvas c, double fade) {
    final body = tintColor == null
        ? elementColor
        : Color.lerp(elementColor, tintColor, 0.30)!;
    final path = Path()
      ..moveTo(-44, -8)
      ..quadraticBezierTo(-58, -90, -34, -148)
      ..quadraticBezierTo(0, -196, 36, -148)
      ..quadraticBezierTo(58, -90, 44, -8)
      ..close();
    c.drawPath(path, Paint()..color = body.withValues(alpha: fade));
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFF09101F).withValues(alpha: fade),
    );
    if (flashStrength > 0.01) {
      c.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: flashStrength * fade),
      );
    }
  }

  void _drawMiniStar(Canvas c, Offset center, double r, double fade) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final rad = i.isEven ? r : r * 0.42;
      final a = -math.pi / 2 + i * (math.pi / 4);
      final pt = Offset(
        center.dx + math.cos(a) * rad,
        center.dy + math.sin(a) * rad,
      );
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    c.drawPath(
      p,
      Paint()..color = const Color(0xFFFFE47A).withValues(alpha: fade),
    );
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF09101F).withValues(alpha: fade),
    );
  }
}
