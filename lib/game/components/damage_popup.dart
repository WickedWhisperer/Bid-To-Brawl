import 'dart:math' as math;

import 'package:bid_to_brawl/core/theme.dart';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

enum DamagePopupStyle {
  normal,
  weak,
  resist,
  heal,
  stamina,
  burn,
  stun,
  immune,
  shield,
  absorbed,
}

class DamagePopup extends PositionComponent {
  DamagePopup({
    required this.text,
    required this.style,
    required Vector2 position,
    this.animSpeed = 1,
    int? seed,
  }) : _rng = math.Random(seed),
       super(
         position: position,
         size: Vector2(220, 100),
         anchor: Anchor.center,
       );
  final String text;
  final DamagePopupStyle style;
  final math.Random _rng;
  double animSpeed;
  double _elapsed = 0;
  late final double _drift = (_rng.nextDouble() - .5) * 44;
  double get _duration => .70 / animSpeed.clamp(.5, 4).toDouble();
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
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final pop = t < .18
        ? .6 + .58 * (t / .18)
        : t < .35
        ? 1.18 - .18 * ((t - .18) / .17)
        : 1.0;
    final fade = t < .65
        ? 1.0
        : (1 - (t - .65) / .35).clamp(0.0, 1.0);
    final color = switch (style) {
      DamagePopupStyle.normal => const Color(0xffffffff),
      DamagePopupStyle.weak => const Color(0xffffa000),
      DamagePopupStyle.resist => const Color(0xffb0bec5),
      DamagePopupStyle.heal => const Color(0xff66bb6a),
      DamagePopupStyle.stamina => const Color(0xff29b6f6),
      DamagePopupStyle.burn => const Color(0xffff7043),
      DamagePopupStyle.stun => const Color(0xfffff176),
      DamagePopupStyle.immune => const Color(0xff80deea),
      DamagePopupStyle.shield => const Color(0xff4fc3f7),
      DamagePopupStyle.absorbed => const Color(0xffb3e5fc),
    };
    final base = switch (style) {
      DamagePopupStyle.weak => 36.0,
      DamagePopupStyle.resist || DamagePopupStyle.absorbed => 22.0,
      DamagePopupStyle.stamina => 24.0,
      DamagePopupStyle.burn || DamagePopupStyle.immune => 26.0,
      DamagePopupStyle.shield => 25.0,
      _ => 28.0,
    };
    final dy = -72 * t * (1 - t * .25);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: gameTextStyles.display.copyWith(
          fontFamily: 'Lilita One',
          fontSize: base,
          color: color.withValues(alpha: fade),
          fontWeight: FontWeight.w900,
          shadows: [
            Shadow(
              color: const Color(0xff0e1320).withValues(alpha: fade),
              offset: const Offset(2, 2),
              blurRadius: 0,
            ),
            Shadow(
              color: const Color(0xff0e1320).withValues(alpha: fade),
              offset: const Offset(-2, -2),
              blurRadius: 0,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.x);
    c.save();
    c.translate(size.x / 2 + _drift * t, size.y / 2 + dy);
    c.scale(pop);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }
}
