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
      if (kind == 'nature') {
        c.save();
        c.translate(size.x / 2 + x, size.y / 2 + y);
        c.rotate(p.angle);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2.5, height: r),
          paint,
        );
        c.restore();
      } else if (kind == 'light' || kind == 'empower' || kind == 'stun') {
        final path = Path()
          ..moveTo(size.x / 2 + x, size.y / 2 + y - r * 2)
          ..lineTo(size.x / 2 + x + r * .5, size.y / 2 + y - r * .5)
          ..lineTo(size.x / 2 + x + r * 2, size.y / 2 + y)
          ..lineTo(size.x / 2 + x + r * .5, size.y / 2 + y + r * .5)
          ..lineTo(size.x / 2 + x, size.y / 2 + y + r * 2)
          ..lineTo(size.x / 2 + x - r * .5, size.y / 2 + y + r * .5)
          ..lineTo(size.x / 2 + x - r * 2, size.y / 2 + y)
          ..lineTo(size.x / 2 + x - r * .5, size.y / 2 + y - r * .5)
          ..close();
        c.drawPath(path, paint);
      } else {
        c.drawCircle(Offset(size.x / 2 + x, size.y / 2 + y), r, paint);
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
