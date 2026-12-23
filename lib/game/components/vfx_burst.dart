import 'dart:math' as math;

import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// Small deterministic canvas particle burst, with no image or blur dependency.
class VfxBurst extends PositionComponent {
  VfxBurst._(
    Vector2 position, {
    required this.color,
    required this.animSpeed,
    required this.count,
    required this.kind,
    int? seed,
  }) : _rng = math.Random(seed),
       super(position: position, size: Vector2.all(150), anchor: Anchor.center);
  factory VfxBurst.element(
    ElementType element,
    Vector2 position, {
    double animSpeed = 1,
    bool isHeavy = false,
  }) => VfxBurst._(
    position,
    color: Color(element.colorHex),
    animSpeed: animSpeed,
    count: isHeavy ? 20 : 14,
    kind: element.name,
  );
  factory VfxBurst.status(
    StatusType status,
    Vector2 position, {
    double animSpeed = 1,
  }) => VfxBurst._(
    position,
    color: switch (status) {
      StatusType.stun => const Color(0xffffeb3b),
      StatusType.burn => const Color(0xffff7043),
      StatusType.shield => const Color(0xff4fc3f7),
      StatusType.empower => const Color(0xffffca28),
    },
    animSpeed: animSpeed,
    count: 14,
    kind: status.name,
  );
  factory VfxBurst.recharge(Vector2 position, {double animSpeed = 1}) =>
      VfxBurst._(
        position,
        color: const Color(0xff29b6f6),
        animSpeed: animSpeed,
        count: 16,
        kind: 'recharge',
      );
  factory VfxBurst.ko(Vector2 position, {double animSpeed = 1}) => VfxBurst._(
    position,
    color: const Color(0xffaaa9b5),
    animSpeed: animSpeed,
    count: 18,
    kind: 'ko',
  );
  final Color color;
  final double animSpeed;
  final int count;
  final String kind;
  final math.Random _rng;
  double _elapsed = 0;
  late final List<_Particle> _particles = List.generate(count, (_) {
    final a = _rng.nextDouble() * math.pi * 2;
    final speed = 35 + _rng.nextDouble() * 95;
    return _Particle(
      a,
      speed,
      .35 + _rng.nextDouble() * .35,
      (_rng.nextDouble() - .5) * 35,
    );
  });
  double get _duration =>
      _particles.fold<double>(0, (m, p) => math.max(m, p.life)) /
      animSpeed.clamp(.5, 4);
  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas c) {
    super.render(c);
    final elapsed = _elapsed * animSpeed.clamp(.5, 4).toDouble();
    for (var i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      final t = (elapsed / p.life).clamp(0.0, 1.0);
      if (t >= 1) {
        continue;
      }
      final x = math.cos(p.angle) * p.speed * elapsed + p.drift * elapsed;
      final y = math.sin(p.angle) * p.speed * elapsed - 28 * elapsed * elapsed;
      final paint = Paint()
        ..color = (kind == 'ko' ? const Color(0xff474957) : color).withValues(
          alpha: (1 - t).clamp(0, 1),
        );
      final r = (kind == 'ko' ? 4.0 : 3.2) * (1 - t * .45);
      final center = Offset(size.x / 2 + x, size.y / 2 + y);
      if (kind == 'nature') {
        c.save();
        c.translate(center.dx, center.dy);
        c.rotate(p.angle);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2.5, height: r),
          paint,
        );
        c.restore();
      } else if (kind == 'light' || kind == 'empower' || kind == 'stun') {
        final path = Path()
          ..moveTo(center.dx, center.dy - r * 2)
          ..lineTo(center.dx + r * .5, center.dy - r * .5)
          ..lineTo(center.dx + r * 2, center.dy)
          ..lineTo(center.dx + r * .5, center.dy + r * .5)
          ..lineTo(center.dx, center.dy + r * 2)
          ..lineTo(center.dx - r * .5, center.dy + r * .5)
          ..lineTo(center.dx - r * 2, center.dy)
          ..lineTo(center.dx - r * .5, center.dy - r * .5)
          ..close();
        c.drawPath(path, paint);
      } else if (kind == 'fire') {
        final flame = Path()
          ..moveTo(center.dx, center.dy - r * 2.1)
          ..quadraticBezierTo(
            center.dx + r * 1.9,
            center.dy - r * .3,
            center.dx + r * .55,
            center.dy + r * 1.25,
          )
          ..quadraticBezierTo(
            center.dx,
            center.dy + r * 2,
            center.dx - r * .65,
            center.dy + r * 1.1,
          )
          ..quadraticBezierTo(
            center.dx - r * 1.8,
            center.dy - r * .25,
            center.dx,
            center.dy - r * 2.1,
          )
          ..close();
        c.drawPath(flame, paint);
      } else if (kind == 'water') {
        final drop = Path()
          ..moveTo(center.dx, center.dy - r * 2)
          ..quadraticBezierTo(
            center.dx + r * 1.8,
            center.dy + r * .2,
            center.dx,
            center.dy + r * 1.7,
          )
          ..quadraticBezierTo(
            center.dx - r * 1.8,
            center.dy + r * .2,
            center.dx,
            center.dy - r * 2,
          )
          ..close();
        c.drawPath(drop, paint);
      } else if (kind == 'dark') {
        c.save();
        c.translate(center.dx, center.dy);
        c.rotate(p.angle + math.pi / 4);
        final shard = Path()
          ..moveTo(0, -r * 2.2)
          ..lineTo(r * .8, -r * .2)
          ..lineTo(r * .45, r * 1.8)
          ..lineTo(-r * .55, r * .65)
          ..close();
        c.drawPath(shard, paint);
        c.restore();
      } else {
        c.drawCircle(center, r, paint);
      }
    }
    if (kind == 'recharge' || kind == 'shield') {
      final t = (_elapsed / _duration).clamp(0.0, 1.0);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(size.x / 2, size.y / 2),
          width: 18 + 80 * t,
          height: 10 + 25 * t,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 1 - t),
      );
    } else if (kind == 'ko') {
      final t = (_elapsed / _duration).clamp(0.0, 1.0);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(size.x / 2, size.y / 2 + 18),
          width: 24 + 92 * t,
          height: 8 + 26 * t,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - t)
          ..color = const Color(0xffaaa9b5).withValues(alpha: .55 * (1 - t)),
      );
    }
  }
}

class _Particle {
  const _Particle(this.angle, this.speed, this.life, this.drift);
  final double angle;
  final double speed;
  final double life;
  final double drift;
}
