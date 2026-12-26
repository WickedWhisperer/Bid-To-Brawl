import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// The compact ZIP's two procedural impact layers, drawn in Flame world space.
class CombatAttackEffect extends PositionComponent {
  CombatAttackEffect._(
    Vector2 position, {
    required this.elementColor,
    required this.animSpeed,
    required this.kind,
    this.isBuff = false,
    this.showSlashMarks = false,
  }) : super(
         position: position,
         size: Vector2.all(260),
         anchor: Anchor.center,
         priority: 10000,
       );

  factory CombatAttackEffect.aoeCharge(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.charge,
  );

  factory CombatAttackEffect.targetImpact(
    Vector2 position, {
    required Color elementColor,
    double animSpeed = 1,
    bool isBuff = false,
    bool showSlashMarks = false,
  }) => CombatAttackEffect._(
    position,
    elementColor: elementColor,
    animSpeed: animSpeed,
    kind: _CombatEffectKind.targetImpact,
    isBuff: isBuff,
    showSlashMarks: showSlashMarks,
  );

  final Color elementColor;
  final double animSpeed;
  final _CombatEffectKind kind;
  final bool isBuff;
  final bool showSlashMarks;
  double _elapsed = 0;

  double get _speed => animSpeed.clamp(0.5, 4).toDouble();
  double get _duration => kind == _CombatEffectKind.charge ? 1.1 : 1.1 * 0.35;

  /// The compact charging rings stop when the attack connects.
  void release() {
    if (kind == _CombatEffectKind.charge) {
      removeFromParent();
    }
  }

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
    } else {
      _drawTargetImpact(canvas, center);
    }
  }

  Paint _glow(double opacity, {double? stroke}) => Paint()
    ..color = elementColor.withValues(alpha: opacity.clamp(0.0, 1.0))
    ..style = stroke == null ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeWidth = stroke ?? 0
    ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 8);

  void _drawCharge(Canvas canvas, Offset center) {
    final t = (_elapsed / 1.1).clamp(0.0, 1.0);
    // Three shrinking rings and a core that grows until the .50 impact beat.
    for (var i = 0; i < 3; i++) {
      final phase = (t * 4 + i / 3) % 1;
      canvas.drawCircle(
        center,
        90 * (1 - phase),
        _glow(phase, stroke: 5),
      );
    }
    canvas.drawCircle(
      center,
      30 * (t / 0.5).clamp(0.0, 1.0),
      _glow(0.8),
    );
  }

  void _drawTargetImpact(Canvas canvas, Offset center) {
    final p = (_elapsed / _duration).clamp(0.0, 1.0);
    final fade = 1 - p;
    canvas.drawCircle(
      center,
      25 + 80 * p,
      _glow(fade, stroke: 9 * (1 - p) + 1),
    );

    for (var i = 0; i < 10; i++) {
      final direction = Offset(
        math.cos(i * math.pi / 5),
        math.sin(i * math.pi / 5),
      );
      final spark = isBuff
          ? center + Offset(
              direction.dx * 45,
              30 - p * 110 + direction.dy * 20,
            )
          : center + direction * (20 + 100 * p);
      canvas.drawCircle(spark, 7 * fade, _glow(fade));
    }

    if (showSlashMarks) {
      for (var i = -1; i <= 1; i++) {
        final start = center + Offset(-45 + i * 22, -45);
        canvas.drawLine(
          start,
          start + Offset(90, 90) * math.min(1, p * 2.5).toDouble(),
          _glow(fade, stroke: 6),
        );
      }
    }
  }
}

/// Six-bead elemental trail from the ZIP's AoE release beat to its impact beat.
class CombatProjectileEffect extends PositionComponent {
  CombatProjectileEffect({
    required Vector2 source,
    required Vector2 target,
    required this.elementColor,
    required this.duration,
    this.animSpeed = 1,
    this.arcHeight = 90,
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
    _elapsed += dt * animSpeed.clamp(0.5, 4).toDouble();
    if (_elapsed >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final progress = (_elapsed / duration).clamp(0.0, 1.0);
    final start = Offset(_source.x - position.x, _source.y - position.y);
    final end = Offset(_target.x - position.x, _target.y - position.y);
    for (var trail = 0; trail < 6; trail++) {
      final t = math.max(0.0, progress - trail * 0.05);
      final point = Offset(
        start.dx + (end.dx - start.dx) * t,
        start.dy + (end.dy - start.dy) * t -
            math.sin(t * math.pi) * arcHeight,
      );
      canvas.drawCircle(
        point,
        18.0 - trail * 2.5,
        Paint()
          ..color = elementColor.withValues(alpha: 1 - trail * 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 8),
      );
    }
  }
}

enum _CombatEffectKind { charge, targetImpact }
