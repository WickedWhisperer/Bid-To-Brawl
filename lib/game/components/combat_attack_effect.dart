import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// Battle-only attack effects rendered in world space, independently of
/// monster sprite transforms. Components remove themselves when their beat ends.
class CombatAttackEffect extends PositionComponent {
  CombatAttackEffect._(
    Vector2 position, {
    required this.elementColor,
    required this.animSpeed,
    required this.kind,
    this.isHeavy = false,
    this.isSpecial = false,
    this.targetCount = 1,
    this.isBuff = false,
    this.showSlashMarks = false,
  }) : super(
         position: position,
         size: Vector2.all(260),
         anchor: Anchor.center,
         priority: 10000,
       );

  factory CombatAttackEffect.slash(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
    bool isHeavy = false,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.slash,
    isHeavy: isHeavy,
  );

  factory CombatAttackEffect.aoeCharge(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
    bool isSpecial = false,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.charge,
    isSpecial: isSpecial,
  );

  factory CombatAttackEffect.aoeImpact(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
    int targetCount = 1,
    bool isHeavy = false,
    bool isSpecial = false,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.aoeImpact,
    targetCount: targetCount,
    isHeavy: isHeavy,
    isSpecial: isSpecial,
  );

  factory CombatAttackEffect.heavyImpact(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.heavyImpact,
    isHeavy: true,
  );

  /// Compact-version impact ring and sparks, rendered separately on each
  /// affected unit. Buff sparks rise; attack sparks scatter outwards.
  factory CombatAttackEffect.targetImpact(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
    bool isHeavy = false,
    bool isBuff = false,
    bool showSlashMarks = false,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.targetImpact,
    isHeavy: isHeavy,
    isBuff: isBuff,
    showSlashMarks: showSlashMarks,
  );

  final Color elementColor;
  final double animSpeed;
  final _CombatEffectKind kind;
  final bool isHeavy;
  final bool isSpecial;
  final int targetCount;
  final bool isBuff;
  final bool showSlashMarks;
  double _elapsed = 0;
  bool _released = false;

  void release() {
    if (kind == _CombatEffectKind.charge && !_released) {
      _released = true;
      removeFromParent();
    }
  }

  double get _speed => animSpeed.clamp(.5, 4).toDouble();
  double get _duration => switch (kind) {
    _CombatEffectKind.slash => isHeavy ? .34 : .27,
    _CombatEffectKind.charge => _released ? .34 : 1.8,
    _CombatEffectKind.aoeImpact => isSpecial ? .72 : isHeavy ? .58 : .46,
    _CombatEffectKind.heavyImpact => .40,
    _CombatEffectKind.targetImpact => .385,
  };

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt * _speed;
    if (_elapsed >= _duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final center = Offset(size.x / 2, size.y / 2);
    if (kind == _CombatEffectKind.charge) {
      _drawCharge(canvas, center);
    } else if (kind == _CombatEffectKind.slash) {
      _drawSlash(canvas, center);
    } else if (kind == _CombatEffectKind.heavyImpact) {
      _drawHeavyImpact(canvas, center);
    } else if (kind == _CombatEffectKind.targetImpact) {
      _drawTargetImpact(canvas, center);
    } else {
      _drawAoeImpact(canvas, center);
    }
  }

  void _drawCharge(Canvas canvas, Offset center) {
    if (_released) {
      final progress = (_elapsed / _duration).clamp(0.0, 1.0);
      final fade = 1.0 - progress;
      final radius = 34 + progress * 56;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5 * fade
        ..color = elementColor.withValues(alpha: fade);
      canvas.drawCircle(center, radius, paint);
      canvas.drawCircle(center, radius * .58, paint..strokeWidth = 2.5 * fade);
      canvas.drawCircle(
        center,
        24 * fade,
        Paint()
          ..color = elementColor.withValues(alpha: .18 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      return;
    }

    // Three shrinking rings pulse around the caster as in compact battle.dart.
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSpecial ? 7 : 5
      ..color = elementColor;
    final timelineProgress = (_elapsed / 1.1).clamp(0.0, 1.0);
    for (var i = 0; i < 3; i++) {
      final phase = (timelineProgress * 4 + i / 3) % 1;
      final radius = 90 * (1 - phase);
      canvas.drawCircle(
        center,
        radius,
        paint..color = elementColor.withValues(alpha: .9 * (1 - phase)),
      );
    }
    final coreProgress = (timelineProgress / .5).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      30 * coreProgress,
      Paint()
        ..color = elementColor.withValues(alpha: .8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    if (isSpecial) {
      final pulse = .5 + .5 * math.sin(_elapsed * 9);
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6 - _elapsed * 2.8;
        final node = Offset(
          center.dx + math.cos(angle) * 72,
          center.dy + math.sin(angle) * 72,
        );
        canvas.drawCircle(
          node,
          3.5 + pulse * 2,
          Paint()..color = const Color(0xffffffff).withValues(alpha: .8),
        );
      }
    }
  }

  void _drawSlash(Canvas canvas, Offset center) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final fade = math.sin(t * math.pi);
    final sweep = -1.05 + t * 2.1;
    final rect = Rect.fromCenter(center: center, width: 150, height: 118);
    final start = sweep - 1.05;
    final end = sweep + .55;
    final path = Path()..addArc(rect, start, end - start);
    final width = isHeavy ? 13.0 : 8.0;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width + 8
        ..color = elementColor.withValues(alpha: fade * .22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = Color.lerp(const Color(0xffffffff), elementColor, .62)!
            .withValues(alpha: fade),
    );
    final tip = Offset(
      center.dx + math.cos(end) * 75,
      center.dy + math.sin(end) * 59,
    );
    canvas.drawCircle(
      tip,
      (isHeavy ? 13 : 9) * fade,
      Paint()..color = const Color(0xffffffff).withValues(alpha: fade * .9),
    );
  }

  void _drawAoeImpact(Canvas canvas, Offset center) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    final fade = 1 - t;
    final spread = 42 + eased * (isSpecial ? 170 : targetCount > 1 ? 115 : 82);
    final height = 18 + eased * (isSpecial ? 64 : 36);
    final stroke = isSpecial ? 10.0 : isHeavy ? 9.0 : 6.0;
    final ringCount = isSpecial ? 5 : 3;
    for (var ring = 0; ring < ringCount; ring++) {
      final phase = (eased + ring * .17).clamp(0.0, 1.0);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + (ring - 1) * 10),
          width: (spread + ring * (isSpecial ? 18 : 15)) * 2,
          height: height + ring * (isSpecial ? 12 : 9),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke - ring
          ..color = elementColor.withValues(alpha: fade * (1 - phase) * (isSpecial ? 1.0 : .9)),
      );
    }
    final burst = Paint()
      ..color = elementColor.withValues(alpha: fade * .18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: spread * 2.2, height: height * 2),
      burst,
    );
    for (var i = 0; i < (isSpecial ? 18 : 10); i++) {
      final angle = i * math.pi / (isSpecial ? 9 : 5);
      final inner = spread * .55;
      final outer = spread * (1.0 + eased * .35);
      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * inner,
            center.dy + math.sin(angle) * inner * .35),
        Offset(center.dx + math.cos(angle) * outer,
            center.dy + math.sin(angle) * outer * .35),
        Paint()
          ..strokeWidth = isSpecial ? 4.8 : isHeavy ? 4 : 2.5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xffffffff).withValues(alpha: fade * .72),
      );
    }
    if (isSpecial) {
      canvas.drawCircle(
        center,
        34 + eased * 52,
        Paint()
          ..color = const Color(0xffffffff).withValues(alpha: fade * .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
  }

  void _drawTargetImpact(Canvas canvas, Offset center) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final progress = 1 - math.pow(1 - t, 3).toDouble();
    final fade = 1 - t;
    final radius = 25 + 80 * progress;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (9 * (1 - progress) + 1) * (isHeavy ? 1.25 : 1)
      ..color = elementColor.withValues(alpha: fade);
    canvas.drawCircle(center, radius, ringPaint);
    canvas.drawCircle(
      center,
      radius * .72,
      ringPaint
        ..strokeWidth = 2.5 * fade
        ..color = const Color(0xffffffff).withValues(alpha: fade * .8),
    );

    for (var i = 0; i < 10; i++) {
      final angle = i * math.pi / 5;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final spark = isBuff
          ? center + Offset(
              direction.dx * 45,
              30 - progress * 110 + direction.dy * 20,
            )
          : center + direction * (20 + 100 * progress);
      canvas.drawCircle(
        spark,
        7 * fade,
        Paint()
          ..color = const Color(0xffffffff).withValues(alpha: fade * .9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    if (showSlashMarks) {
      for (var i = -1; i <= 1; i++) {
        final start = center + Offset(-45 + i * 22, -45);
        final end = start + Offset(90, 90) * math.min(1.0, progress * 2.5).toDouble();
        canvas.drawLine(
          start,
          end,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = isHeavy ? 8 : 6
            ..color = elementColor.withValues(alpha: fade),
        );
      }
    }
  }

  void _drawHeavyImpact(Canvas canvas, Offset center) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    final fade = 1 - t;
    final radius = 18 + eased * 82;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10 * fade
      ..color = elementColor.withValues(alpha: fade * .9);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 2.0, height: radius * .72),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 1.35, height: radius * .42),
      paint..strokeWidth = 4.5 * fade,
    );
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final inner = radius * .62;
      final outer = radius * (1.0 + .35 * eased);
      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * inner,
            center.dy + math.sin(angle) * inner * .45),
        Offset(center.dx + math.cos(angle) * outer,
            center.dy + math.sin(angle) * outer * .45),
        Paint()
          ..strokeWidth = 3.5 * fade
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xffffffff).withValues(alpha: fade * .88),
      );
    }
  }
}


/// A travelling elemental orb with a short trailing wake, used by AoE casts.
/// The component is positioned in world-local coordinates and never affects
/// combat state; the battle engine still resolves damage at the actor impact.
class CombatProjectileEffect extends PositionComponent {
  CombatProjectileEffect({
    required Vector2 source,
    required Vector2 target,
    required this.elementColor,
    required this.duration,
    this.animSpeed = 1,
    this.arcHeight = 88,
  }) : _source = source.clone(),
       _target = target.clone(),
       super(
         position: Vector2(
           math.min(source.x, target.x) - 24,
           math.min(source.y, target.y) - arcHeight - 24,
         ),
         size: Vector2(
           math.max((source.x - target.x).abs() + 48, 48).toDouble(),
           math.max((source.y - target.y).abs() + arcHeight + 48, 48).toDouble(),
         ),
         anchor: Anchor.topLeft,
         priority: 10001,
       );

  final Color elementColor;
  final double duration;
  final double animSpeed;
  final double arcHeight;
  final Vector2 _source;
  final Vector2 _target;
  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt * animSpeed.clamp(.5, 4).toDouble();
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final progress = (_elapsed / duration).clamp(0.0, 1.0);
    final start = Offset(_source.x - position.x, _source.y - position.y);
    final end = Offset(_target.x - position.x, _target.y - position.y);

    for (var trail = 0; trail < 6; trail++) {
      final t = math.max(0.0, progress - trail * .05);
      final point = Offset(
        start.dx + (end.dx - start.dx) * t,
        start.dy + (end.dy - start.dy) * t -
            math.sin(t * math.pi) * arcHeight,
      );
      final radius = 18.0 - trail * 2.5;
      final alpha = 1.0 - trail * .13;
      canvas.drawCircle(
        point,
        radius + 5,
        Paint()
          ..color = elementColor.withValues(alpha: alpha * .22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawCircle(
        point,
        radius,
        Paint()..color = elementColor.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        point,
        radius * .36,
        Paint()..color = const Color(0xffffffff).withValues(alpha: alpha * .9),
      );
    }
  }
}

enum _CombatEffectKind { slash, charge, aoeImpact, heavyImpact, targetImpact }
