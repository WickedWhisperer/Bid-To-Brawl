import 'dart:math' as math;

import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

/// How a move is acted out.
enum AttackStyle {
  /// Dash in and strike.
  lunge,

  /// Jumping heavy hit.
  leap,

  /// Charge up and fire orbs at every enemy.
  cast,

  /// Glow and rising sparks on allies.
  buff;

  static AttackStyle of(MoveDef move) => switch (move.targetType) {
    TargetType.allEnemies => cast,
    TargetType.singleEnemy => move.powerMult >= 1.3 ? leap : lunge,
    _ => buff,
  };
}

Color effectColor(ElementType element) => switch (element) {
  ElementType.fire => Colors.deepOrange,
  ElementType.water => Colors.lightBlue,
  ElementType.nature => Colors.lightGreen,
  ElementType.light => Colors.yellow,
  ElementType.dark => Colors.purpleAccent,
};

/// Draws cast circles, flying orbs, slash marks and impact bursts for one move.
class CombatEffect extends PositionComponent {
  CombatEffect({
    required this.style,
    required this.color,
    required Vector2 source,
    required List<Vector2> targets,
    required this.animSpeed,
  }) : source = source.toOffset(),
       targets = [for (final target in targets) target.toOffset()],
       super(priority: 2000);

  final AttackStyle style;
  final Color color;
  final Offset source;
  final List<Offset> targets;
  final double animSpeed;
  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt * animSpeed;
    if (_elapsed >= CombatTiming.moveSec) {
      removeFromParent();
    }
  }

  Paint _glow(double opacity, [double? stroke]) => Paint()
    ..color = color.withValues(alpha: opacity.clamp(0, 1).toDouble())
    ..style = stroke == null ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeWidth = stroke ?? 0
    ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 8);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    const impact = CombatTiming.impactAt;
    final t = _elapsed / CombatTiming.moveSec;
    final charging = style == AttackStyle.cast || style == AttackStyle.buff;
    if (charging && t < impact) {
      // Shrinking rings around the caster.
      for (var i = 0; i < 3; i++) {
        final p = (t * 4 + i / 3) % 1;
        canvas.drawCircle(source, 135 * (1 - p), _glow(p, 7));
      }
      canvas.drawCircle(source, 45 * t / impact, _glow(.8));
    }
    if (style == AttackStyle.cast && t > .25 && t < impact) {
      _drawProjectiles(canvas, (t - .25) / (impact - .25));
    }
    if (t >= impact && t < .85) {
      final p = (t - impact) / .35;
      for (final at in targets) {
        _drawBurst(canvas, at, p);
      }
    }
  }

  /// Orbs with fading trails that arc from the caster to every target.
  void _drawProjectiles(Canvas canvas, double p) {
    for (final end in targets) {
      for (var trail = 0; trail < 6; trail++) {
        final q = math.max(0, p - trail * .05).toDouble();
        final at =
            Offset.lerp(source, end, q)! -
            Offset(0, math.sin(q * math.pi) * 135);
        canvas.drawCircle(at, 27.0 - trail * 3.75, _glow(1 - trail * .15));
      }
    }
  }

  void _drawBurst(Canvas canvas, Offset at, double p) {
    canvas.drawCircle(at, 38 + 120 * p, _glow(1 - p, 13 * (1 - p) + 1));
    for (var i = 0; i < 10; i++) {
      final direction = Offset.fromDirection(i * math.pi / 5);
      // Buffs float sparks upward, attacks throw them outward.
      final spark = style == AttackStyle.buff
          ? at + Offset(direction.dx * 68, 45 - p * 165 + direction.dy * 30)
          : at + direction * (30 + 150 * p);
      canvas.drawCircle(spark, 10 * (1 - p), _glow(1 - p));
    }
    if (style == AttackStyle.lunge || style == AttackStyle.leap) {
      final length = math.min(1, p * 2.5).toDouble();
      for (var i = -1; i <= 1; i++) {
        final from = at + Offset(-68.0 + i * 33, -68);
        canvas.drawLine(
          from,
          from + const Offset(135, 135) * length,
          _glow(1 - p, 9),
        );
      }
    }
  }
}
