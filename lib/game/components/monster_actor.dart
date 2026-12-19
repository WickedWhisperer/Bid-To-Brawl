import 'dart:math' as math;

import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable monster preview and battle actor, drawn procedurally by default.
class MonsterActor extends PositionComponent {
  MonsterActor({
    required this.monsterId,
    required this.name,
    required this.elementColor,
    required this.facingSign,
    required this.actorScale,
    required this.isBoss,
    this.tintColor,
    super.position,
  }) : homePosition = (position ?? Vector2.zero()).clone(),
       super(
         size: Vector2(180, 230),
         anchor: Anchor.bottomCenter,
       );
  factory MonsterActor.fromUnit(BattleUnit unit, {Vector2? position}) =>
      MonsterActor.fromDef(
        unit.monsterDef,
        position: position,
        team: unit.team,
        scale: unit.scale,
        isBoss: unit.isBoss,
        tintHex: unit.tintHex,
      );
  factory MonsterActor.fromDef(
    MonsterDef def, {
    Vector2? position,
    int team = 0,
    double scale = 1,
    bool? isBoss,
    String? tintHex,
  }) => MonsterActor(
    monsterId: def.id,
    name: def.name,
    elementColor: Color(def.element.colorHex),
    facingSign: team == 0 ? 1 : -1,
    actorScale: scale,
    isBoss: isBoss ?? def.isBoss,
    tintColor: parseTint(tintHex),
    position: position,
  );
  final String monsterId;
  final String name;
  final Color elementColor;
  final double facingSign;
  final double actorScale;
  final bool isBoss;
  final Color? tintColor;
  final Vector2 homePosition;
  double animSpeed = 1;
  double actorOpacity = 1;
  double flashStrength = 0;
  bool isActiveTurn = false;
  bool isTargetable = false;
  bool isDimmed = false;
  bool isEmpowerActive = false;
  bool isShieldActive = false;
  bool isBurnActive = false;
  bool isStunned = false;
  bool isDefeated = false;
  double _time = 0;
  double _hurt = 0;
  double _ko = 0;
  double _cast = 0;
  double _lunge = 0;
  double _freeze = 0;
  double _phase = 0;
  double _bob = 0;
  Vector2 get footAnchor => absolutePosition.clone();
  Vector2 get centerAnchor => absolutePosition + Vector2(0, -size.y * .52);
  Vector2 get headAnchor => absolutePosition + Vector2(0, -size.y * .95);
  static Color? parseTint(String? value) {
    if (value == null) {
      return null;
    }
    try {
      var s = value.trim().replaceFirst('#', '');
      if (s.startsWith('0x')) {
        s = s.substring(2);
      }
      final n = int.parse(s, radix: 16);
      return Color(s.length <= 6 ? 0xff000000 | n : n);
    } on Object catch (_) {
      return null;
    }
  }

  @override
  void onMount() {
    super.onMount();
    _phase = (identityHashCode(this) % 1000) / 1000 * math.pi * 2;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final d = dt * animSpeed.clamp(.5, 4);
    _time += d;
    _hurt = math.max(0, _hurt - d);
    _cast = math.max(0, _cast - d);
    _lunge = math.max(0, _lunge - d);
    _freeze = math.max(0, _freeze - d);
    _ko += isDefeated ? d : 0;
    _bob = math.sin(_time * 4 + _phase) * (isStunned ? 2 : 5);
    if (!isDefeated && _hurt > 0) {
      flashStrength = (_hurt / .09).clamp(0, 1);
    }
  }

  Future<void> playAttackLunge(
    Vector2 targetWorldPos, {
    VoidCallback? onImpact,
  }) async {
    final start = position.clone();
    position.add(Vector2(-22 * facingSign, 0));
    await Future<void>.delayed(
      Duration(milliseconds: (120 / animSpeed.clamp(.5, 4)).round()),
    );
    position.setFrom(start + (targetWorldPos - start) * .65);
    onImpact?.call();
    _freeze = .06;
    await Future<void>.delayed(
      Duration(milliseconds: (60 / animSpeed.clamp(.5, 4)).round()),
    );
    position.setFrom(homePosition);
  }

  Future<void> playCast({Color glowColor = const Color(0xffffd54f)}) async {
    _cast = .35;
    await Future<void>.delayed(
      Duration(milliseconds: (350 / animSpeed.clamp(.5, 4)).round()),
    );
  }

  Future<void> playHurt({bool isHeavy = false}) async {
    _hurt = .15;
    position.x -= isHeavy ? 18 : 12;
    await Future<void>.delayed(
      Duration(milliseconds: (150 / animSpeed.clamp(.5, 4)).round()),
    );
    position.setFrom(homePosition);
  }

  set stunned(bool value) => isStunned = value;
  Future<void> playKo() async {
    isDefeated = true;
    _ko = 0;
    await Future<void>.delayed(
      Duration(milliseconds: (420 / animSpeed.clamp(.5, 4)).round()),
    );
  }

  void resetToHome() {
    position.setFrom(homePosition);
    actorOpacity = 1;
    isDefeated = false;
    isStunned = false;
  }

  void setStatusVisuals({
    bool? stunned,
    bool? burned,
    bool? shielded,
    bool? empowered,
  }) {
    if (stunned != null) {
      isStunned = stunned;
    }
    if (burned != null) {
      isBurnActive = burned;
    }
    if (shielded != null) {
      isShieldActive = shielded;
    }
    if (empowered != null) {
      isEmpowerActive = empowered;
    }
  }

  bool containsPointLocal(Vector2 p) =>
      (p.x - absolutePosition.x).abs() <= size.x * actorScale * .48 &&
      (p.y - absolutePosition.y).abs() <= size.y * actorScale;
  @override
  void render(Canvas c) {
    super.render(c);
    if (isDefeated && _ko > .42) {
      return;
    }
    final fade = isDefeated ? (1 - _ko / .42).clamp(0.0, 1.0) : actorOpacity;
    final cx = size.x / 2;
    final foot = size.y;
    final sy = 1 + math.sin(_time * 3.7 + _phase) * .022;
    c.save();
    c.translate(cx, foot + _bob);
    c.scale(facingSign * actorScale, actorScale * sy);
    c.rotate(isDefeated ? -.28 * facingSign * (_ko / .42) : 0);
    const dark = Color(0xff151b28);
    final base = elementColor;
    final tint = tintColor;
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final body = tint == null ? base : mix(base, tint, .32);
    final alpha = fade;
    final p = Paint()..color = dark.withValues(alpha: alpha);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(cx, foot - 8),
        width: 110 * sy,
        height: 20 / sy,
      ),
      Paint()..color = Colors.black.withValues(alpha: .3 * alpha),
    );
    final bodyPath = Path()
      ..moveTo(cx - 48, foot - 26)
      ..quadraticBezierTo(cx - 63, foot - 100, cx - 38, foot - 160)
      ..quadraticBezierTo(cx, foot - 220, cx + 40, foot - 160)
      ..quadraticBezierTo(cx + 65, foot - 90, cx + 46, foot - 26)
      ..close();
    c.drawPath(bodyPath, p);
    c.drawPath(bodyPath, Paint()..color = body.withValues(alpha: alpha));
    final shade = Path()
      ..moveTo(cx, foot - 24)
      ..lineTo(cx + 45, foot - 30)
      ..lineTo(cx + 36, foot - 150)
      ..lineTo(cx, foot - 180)
      ..close();
    c.drawPath(
      shade,
      Paint()..color = mix(body, dark, .38).withValues(alpha: alpha),
    );
    // Species-specific crest, fins, antlers, wings or crown silhouette.
    final accent = Paint()
      ..color = Color.lerp(body, Colors.white, .32)!.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    if (monsterId == 'pyroclaw' || monsterId == 'cinderdart') {
      c.drawLine(
        Offset(cx - 25, foot - 160),
        Offset(cx - 43, foot - 205),
        accent,
      );
      c.drawLine(
        Offset(cx + 22, foot - 160),
        Offset(cx + 44, foot - 201),
        accent,
      );
      c.drawOval(
        Rect.fromLTWH(cx + 38, foot - 80, 42, 16),
        Paint()..color = const Color(0xffff8f00).withValues(alpha: alpha),
      );
    } else if (monsterId == 'tideguard') {
      c.drawLine(
        Offset(cx - 38, foot - 132),
        Offset(cx - 72, foot - 164),
        accent,
      );
      c.drawLine(
        Offset(cx + 38, foot - 132),
        Offset(cx + 72, foot - 164),
        accent,
      );
    } else if (monsterId == 'briarhide') {
      for (var s = -1; s <= 1; s += 2) {
        c.drawLine(
          Offset(cx + s * 20, foot - 168),
          Offset(cx + s * 42, foot - 210),
          accent,
        );
      }
    } else if (monsterId == 'luxwing') {
      c.drawOval(
        Rect.fromCenter(center: Offset(cx, foot - 212), width: 44, height: 12),
        accent,
      );
      c.drawLine(
        Offset(cx - 40, foot - 122),
        Offset(cx - 82, foot - 174),
        accent,
      );
      c.drawLine(
        Offset(cx + 40, foot - 122),
        Offset(cx + 82, foot - 174),
        accent,
      );
    } else if (monsterId == 'dreadmonarch') {
      for (var s = -1; s <= 1; s += 2) {
        c.drawLine(
          Offset(cx + s * 20, foot - 164),
          Offset(cx + s * 54, foot - 224),
          accent,
        );
      }
      c.drawCircle(
        Offset(cx, foot - 102),
        12,
        Paint()..color = const Color(0xffb14bff).withValues(alpha: alpha),
      );
    } else {
      c.drawLine(
        Offset(cx - 20, foot - 164),
        Offset(cx - 38, foot - 198),
        accent,
      );
      c.drawLine(
        Offset(cx + 20, foot - 164),
        Offset(cx + 38, foot - 198),
        accent,
      );
    }
    final eyeColor = monsterId == 'vexshade'
        ? const Color(0xffff48d2)
        : const Color(0xffffefaa);
    for (final s in [-1, 1]) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(cx + s * 17, foot - 145),
          width: 13,
          height: 7,
        ),
        Paint()..color = eyeColor.withValues(alpha: alpha),
      );
    }
    if (flashStrength > 0) {
      c.drawPath(
        bodyPath,
        Paint()..color = Colors.white.withValues(alpha: flashStrength * alpha),
      );
    }
    if (isActiveTurn) {
      c.drawOval(
        Rect.fromCenter(center: Offset(cx, foot), width: 140, height: 26),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xffffd54f).withValues(alpha: .8),
      );
    }
    c.restore();
  }
}
