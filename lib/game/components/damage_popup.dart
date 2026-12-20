import 'dart:math' as math;

import 'package:bid_to_brawl/core/constants.dart';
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

  late final double _drift = (_rng.nextDouble() - 0.5) * 44;
  late final Color _fillColor = switch (style) {
    DamagePopupStyle.normal => AppPalette.dmgNormal,
    DamagePopupStyle.weak => AppPalette.dmgWeak,
    DamagePopupStyle.resist => AppPalette.dmgResist,
    DamagePopupStyle.heal => AppPalette.healPop,
    DamagePopupStyle.stamina => AppPalette.stamina,
    DamagePopupStyle.burn => AppPalette.critGlow,
    DamagePopupStyle.stun => AppPalette.goldBright,
    DamagePopupStyle.immune => AppPalette.shield,
    DamagePopupStyle.shield => AppPalette.shield,
    DamagePopupStyle.absorbed => AppPalette.textSecondary,
  };
  late final double _fontSize = switch (style) {
    DamagePopupStyle.weak => 38.0,
    DamagePopupStyle.resist || DamagePopupStyle.absorbed => 23.0,
    DamagePopupStyle.stamina => 24.0,
    DamagePopupStyle.burn || DamagePopupStyle.immune => 26.0,
    DamagePopupStyle.shield => 25.0,
    _ => 29.0,
  };
  late final double _strokeWidth = style == DamagePopupStyle.weak ? 5.5 : 4.5;

  late final TextPainter _strokeTp = _buildPainter(1.0, isStroke: true);
  late final TextPainter _fillTp = _buildPainter(1.0, isStroke: false);

  double get _duration => CombatTiming.popupLifeSec / animSpeed.clamp(0.5, 4.0);

  TextPainter _buildPainter(double alpha, {required bool isStroke}) {
    final stroke = AppPalette.ink.withValues(alpha: alpha);
    final base = gameTextStyles.display.copyWith(fontSize: _fontSize);
    final style = isStroke
        ? base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = _strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..strokeCap = StrokeCap.round
              ..color = stroke,
            shadows: [
              Shadow(color: stroke, offset: const Offset(0, 2.5)),
            ],
          )
        : base.copyWith(color: _fillColor.withValues(alpha: alpha));
    return TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.x);
  }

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
    final pop = t < 0.16
        ? 0.55 + 0.70 * (t / 0.16)
        : t < 0.30
        ? 1.25 - 0.25 * ((t - 0.16) / 0.14)
        : 1.0;
    final fade = t < 0.65 ? 1.0 : (1.0 - (t - 0.65) / 0.35).clamp(0.0, 1.0);
    final dy = -68.0 * (1.0 - (1.0 - t) * (1.0 - t));

    final strokeTp = fade >= 0.99
        ? _strokeTp
        : _buildPainter(fade, isStroke: true);
    final fillTp = fade >= 0.99
        ? _fillTp
        : _buildPainter(fade, isStroke: false);

    c.save();
    c.translate(size.x / 2 + _drift * t, size.y / 2 + dy);
    c.scale(pop);
    final offset = Offset(-fillTp.width / 2, -fillTp.height / 2);
    strokeTp.paint(c, offset);
    fillTp.paint(c, offset);
    c.restore();
  }
}
