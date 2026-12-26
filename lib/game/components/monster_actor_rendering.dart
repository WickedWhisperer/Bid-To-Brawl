part of 'monster_actor.dart';

/// A mounted Flame layer for effects behind or in front of the monster sprite.
class _MonsterActorLayer extends PositionComponent {
  _MonsterActorLayer(
    this.actor, {
    required this.foreground,
    required int layerPriority,
  }) : super(
         position: Vector2.zero(),
         size: actor.size.clone(),
         anchor: Anchor.topLeft,
         priority: layerPriority,
       );

  final MonsterActor actor;
  final bool foreground;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    if (foreground) {
      actor._renderForeground(canvas);
    } else {
      actor._renderBackground(canvas);
    }
  }
}

/// Fallback used only when a bundled monster image cannot be loaded.
class _MonsterActorFallbackSprite extends PositionComponent {
  _MonsterActorFallbackSprite(
    this.actor, {
    required int layerPriority,
  }) : super(
         size: Vector2.all(actor._spriteBoxSize),
         anchor: Anchor.bottomCenter,
         position: Vector2(actor.size.x / 2, actor.size.y),
         priority: layerPriority,
       );

  final MonsterActor actor;
  double opacity = 1;
  double flashStrength = 0;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final centerX = size.x / 2;
    final bottom = size.y.toDouble();
    final body = actor.tintColor == null
        ? actor.elementColor
        : Color.lerp(actor.elementColor, actor.tintColor, 0.30)!;
    final path = ui.Path()
      ..moveTo(centerX - 44, bottom - 8)
      ..quadraticBezierTo(centerX - 58, bottom - 90, centerX - 34, bottom - 148)
      ..quadraticBezierTo(centerX, bottom - 196, centerX + 36, bottom - 148)
      ..quadraticBezierTo(centerX + 58, bottom - 90, centerX + 44, bottom - 8)
      ..close();
    canvas.drawPath(
      path,
      ui.Paint()..color = body.withValues(alpha: opacity),
    );
    canvas.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xff09101f).withValues(alpha: opacity),
    );
    if (flashStrength > 0.01) {
      canvas.drawPath(
        path,
        ui.Paint()
          ..color = const Color(0xffffffff)
              .withValues(alpha: flashStrength * opacity),
      );
    }
  }
}

extension _MonsterActorRendering on MonsterActor {
  void _renderBackground(ui.Canvas canvas) {
    final fade = _renderOpacity;
    if (fade <= 0.01) return;
    final ground = ui.Offset(size.x / 2, size.y);
    final pulse = 0.5 + 0.5 * math.sin(_time * 4.8);

    if (isActiveTurn && !isDefeated) {
      final width = (146 + pulse * 14) * actorScale;
      final height = (34 + pulse * 4) * actorScale;
      canvas.drawOval(
        ui.Rect.fromCenter(center: ground, width: width, height: height),
        ui.Paint()..color = const Color(0xfff7c932).withValues(alpha: 0.22 * fade),
      );
      canvas.drawOval(
        ui.Rect.fromCenter(center: ground, width: width, height: height),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..color = const Color(0xffffe47a)
              .withValues(alpha: (0.65 + 0.30 * pulse) * fade),
      );
    }

    if (isTargetable && !isDefeated) {
      final width = (158 + pulse * 18) * actorScale;
      final height = (40 + pulse * 5) * actorScale;
      canvas.drawOval(
        ui.Rect.fromCenter(center: ground, width: width, height: height),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xffff6961)
              .withValues(alpha: (0.55 + 0.40 * pulse) * fade),
      );
    }

    final liftFactor = (1 - (-_hoverOffset) / 90).clamp(0.65, 1.0);
    final shadowWidth = 132 * actorScale * liftFactor * _poseScaleX;
    final shadowHeight = 26 * actorScale * liftFactor;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ground,
        width: shadowWidth,
        height: shadowHeight,
      ),
      ui.Paint()
        ..color = const Color(0xff060a14)
            .withValues(alpha: 0.45 * liftFactor * fade)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
    );

    if (isEmpowerActive && !isDefeated) {
      final auraHeight = 190 * actorScale;
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(
            size.x / 2,
            size.y - auraHeight * 0.46 + _hoverOffset,
          ),
          width: (155 + pulse * 18) * actorScale,
          height: auraHeight * 0.94 + pulse * 12,
        ),
        ui.Paint()
          ..color = const Color(0xffffc107)
              .withValues(alpha: (0.16 + 0.12 * pulse) * fade)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 12),
      );
    }

    if (_castGlow > 0) {
      final radius = (95 + (1 - _castGlow) * 75) * actorScale;
      canvas.drawCircle(
        ui.Offset(
          size.x / 2,
          size.y - 98 * actorScale + _hoverOffset,
        ),
        radius,
        ui.Paint()
          ..color = _castColor.withValues(alpha: _castGlow * 0.36 * fade)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 14),
      );
    }
  }

  void _renderForeground(ui.Canvas canvas) {
    final fade = _renderOpacity;
    if (fade <= 0.01) return;
    final pulse = 0.5 + 0.5 * math.sin(_time * 4.8);

    if (isShieldActive && !isDefeated) {
      final center = ui.Offset(
        size.x / 2,
        size.y - 96 * actorScale + _hoverOffset,
      );
      final rect = ui.Rect.fromCenter(
        center: center,
        width: 178 * actorScale,
        height: 204 * actorScale,
      );
      canvas.drawOval(
        rect,
        ui.Paint()..color = const Color(0xff4fc3f7).withValues(alpha: 0.14 * fade),
      );
      canvas.drawOval(
        rect,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xff8eeaff)
              .withValues(alpha: (0.55 + 0.25 * pulse) * fade),
      );
    }

    if (isBurnActive && !isDefeated) {
      for (var i = 0; i < 4; i++) {
        final t = (_time * 1.4 + i * 0.27) % 1.0;
        final x = math.sin(_time * 4 + i * 2.1) * 48 * actorScale;
        final y = size.y - (26 + t * 150) * actorScale + _hoverOffset;
        final radius = (7 - t * 4.5) * actorScale;
        final emberColor = Color.lerp(
          const Color(0xffffd54f),
          const Color(0xffff5722),
          t,
        )!;
        canvas.drawCircle(
          ui.Offset(size.x / 2 + x, y),
          radius,
          ui.Paint()..color = emberColor.withValues(alpha: (1 - t) * 0.85 * fade),
        );
      }
    }

    if (isStunned && !isDefeated) {
      final headY = size.y - 205 * actorScale + _hoverOffset;
      for (var i = 0; i < 3; i++) {
        final angle = _time * 4.2 + i * (math.pi * 2 / 3);
        final starCenter = ui.Offset(
          size.x / 2 + math.cos(angle) * 40 * actorScale,
          headY + math.sin(angle) * 10 * actorScale,
        );
        _drawMiniStar(canvas, starCenter, 9 * actorScale, fade);
      }
    }
  }

  void _drawMiniStar(
    ui.Canvas canvas,
    ui.Offset center,
    double radius,
    double fade,
  ) {
    final path = ui.Path();
    for (var i = 0; i < 8; i++) {
      final pointRadius = i.isEven ? radius : radius * 0.42;
      final angle = -math.pi / 2 + i * (math.pi / 4);
      final point = ui.Offset(
        center.dx + math.cos(angle) * pointRadius,
        center.dy + math.sin(angle) * pointRadius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      ui.Paint()..color = const Color(0xffffe47a).withValues(alpha: fade),
    );
    canvas.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xff09101f).withValues(alpha: fade),
    );
  }
}
