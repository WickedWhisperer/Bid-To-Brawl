import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/game/components/combat_effect.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:material_ui/material_ui.dart';

part 'monster_actor_rendering.dart';

enum _Anim { none, move, hit, victory, ko }

class MonsterActor extends PositionComponent {
  MonsterActor({
    required this.monsterId,
    required this.name,
    required this.elementColor,
    required this.facingSign,
    required this.actorScale,
    required this.isBoss,
    this.spritePath,
    this.tintColor,
    super.position,
  }) : homePosition = (position ?? Vector2.zero()).clone(),
       super(
         size: Vector2(180, 210),
         anchor: Anchor.bottomCenter,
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
    spritePath: def.spritePath,
    tintColor: parseTint(tintHex),
    position: position,
  );

  // Normalized alpha bounds measured from the supplied 512px monster PNGs.
  // The renderer aligns the last opaque row to the ground anchor instead of
  // aligning the transparent image canvas (which made every creature float).
  static const Map<String, (double, double)> _spriteVerticalBounds = {
    'dreadmonarch': (99 / 512, 412 / 512),
    'luxwing': (98 / 512, 413 / 512),
    'pyroclaw': (92 / 512, 420 / 512),
    'vexshade': (90 / 512, 421 / 512),
    'tideguard': (81 / 512, 431 / 512),
    'cinderdart': (95 / 512, 416 / 512),
    'briarhide': (76 / 512, 436 / 512),
  };
  static const Set<String> _leftFacingSprites = {};

  final String monsterId;
  final String name;
  final Color elementColor;
  final double facingSign;
  final double actorScale;
  final bool isBoss;
  final String? spritePath;
  final Color? tintColor;
  final Vector2 homePosition;

  double animSpeed = 1;
  double flashStrength = 0;
  bool isActiveTurn = false;
  bool isTargetable = false;
  bool isDimmed = false;
  bool isEmpowerActive = false;
  bool isShieldActive = false;
  bool isBurnActive = false;
  bool isStunned = false;
  bool isDefeated = false;

  static const double _hitSec = .33;
  static const double _victorySec = .82;

  double _time = 0;
  double _phase = 0;
  double _koProgress = 0;

  bool _loadingSprite = false;
  ui.Image? _spriteImage;

  _Anim _anim = _Anim.none;
  double _elapsed = 0;
  AttackStyle _style = AttackStyle.buff;
  Vector2 _reach = Vector2.zero();
  bool _knockedBack = false;
  VoidCallback? _onImpact;
  Completer<void>? _completer;

  // Pose applied on top of the ground position. Negative lift is upwards.
  double _scaleX = 1;
  double _scaleY = 1;
  double _tilt = 0;
  double _lift = 0;

  double get _renderFlip =>
      _leftFacingSprites.contains(monsterId) ? -facingSign : facingSign;

  String get _imageKey {
    final raw = (spritePath != null && spritePath!.isNotEmpty)
        ? spritePath!
        : 'monsters/$monsterId.png';
    return raw.startsWith('assets/images/') ? raw.substring(14) : raw;
  }

  (double, double) get _spriteBounds =>
      _spriteVerticalBounds[monsterId] ?? (0.16, 0.84);

  double get _scaledVisualHeight =>
      212.0 * (_spriteBounds.$2 - _spriteBounds.$1) * actorScale;

  double get _footInsetRatio => 1.0 - _spriteBounds.$2;

  bool get needsAnchorUpdates => _anim != _Anim.none;

  Vector2 get footAnchor => position.clone();

  Vector2 _visualAnchor(double heightFactor) {
    final localY = -_scaledVisualHeight * heightFactor * _scaleY;
    return position +
        Vector2(
          -localY * math.sin(_tilt),
          _lift + localY * math.cos(_tilt),
        );
  }

  Vector2 get centerAnchor => _visualAnchor(0.50);
  Vector2 get headAnchor => _visualAnchor(0.98);

  /// Body centre while standing at home, used to aim effects.
  Vector2 get homeCenter => homePosition - Vector2(0, _scaledVisualHeight * .5);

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
  Future<void> onLoad() async {
    await super.onLoad();
    await _ensureSpriteLoaded();
  }

  @override
  void onMount() {
    super.onMount();
    _phase = (homePosition.x + homePosition.y) % (math.pi * 2);
    if (_spriteImage == null) {
      _tryReadCache();
      if (_spriteImage == null) {
        unawaited(_ensureSpriteLoaded());
      }
    }
  }

  @override
  void onRemove() {
    _completeAnim();
    super.onRemove();
  }

  void _tryReadCache() {
    final key = _imageKey;
    if (Flame.images.containsKey(key)) {
      _spriteImage = Flame.images.fromCache(key);
    }
  }

  Future<void> _ensureSpriteLoaded() async {
    _tryReadCache();
    if (_spriteImage != null || _loadingSprite) {
      return;
    }
    _loadingSprite = true;
    try {
      _spriteImage = await Flame.images.load(_imageKey);
    } on Object catch (_) {
      // Falls back cleanly to centered silhouette if asset is missing.
    } finally {
      _loadingSprite = false;
    }
  }

  void _completeAnim() {
    final completer = _completer;
    _completer = null;
    _onImpact = null;
    _anim = _Anim.none;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Future<void> _startAnim(_Anim anim) {
    _completeAnim();
    _anim = anim;
    _elapsed = 0;
    final completer = Completer<void>();
    _completer = completer;
    return completer.future;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final d = dt * animSpeed.clamp(0.5, 4.0);
    _time += d;

    position.setFrom(homePosition);
    _lift = 0;
    _tilt = 0;
    flashStrength = 0;
    // Idle: a slow two-second breath with the feet planted.
    final wave = isDefeated ? 0.0 : math.sin(_time * math.pi + _phase);
    _scaleX = 1 - wave * .015;
    _scaleY = 1 + wave * .03;

    if (_anim != _Anim.none) {
      _elapsed += d;
      switch (_anim) {
        case _Anim.move:
          _updateMove(_elapsed / CombatTiming.moveSec);
        case _Anim.hit:
          _updateHit();
          if (_elapsed >= _hitSec) {
            _completeAnim();
          }
        case _Anim.victory:
          final p = (_elapsed / _victorySec).clamp(0.0, 1.0);
          final hop = math.sin(p * math.pi);
          _lift = -hop * 36;
          _scaleY += hop * .1;
          if (_elapsed >= _victorySec) {
            _completeAnim();
          }
        case _Anim.ko:
          // Knocked-out monsters fade and sink once the hit has landed.
          _koProgress = (_elapsed / CombatTiming.koSec).clamp(0.0, 1.0);
          if (_knockedBack && _elapsed < _hitSec) {
            _updateHit();
          }
          _lift = _koProgress * 70;
          if (_elapsed >= CombatTiming.koSec) {
            _completeAnim();
          }
        case _Anim.none:
          break;
      }
    }
    // The attacker is drawn in front of everyone else.
    priority = _anim == _Anim.move ? 1000 : homePosition.y.round();
  }

  void _updateMove(double t) {
    if (t >= CombatTiming.impactAt) {
      final impact = _onImpact;
      _onImpact = null;
      impact?.call();
    }
    if (t >= 1) {
      _completeAnim();
    } else if (_style == AttackStyle.lunge || _style == AttackStyle.leap) {
      _poseStrike(t);
    } else {
      // Cast and buff: rise, swell, then release with a forward jerk.
      final p = math.sin(math.min(1, t / .8) * math.pi);
      _lift = -p * 48;
      _scaleX += p * .12;
      _scaleY += p * .12;
      if (t > .4 && t < .6) {
        position.x += facingSign * 40;
      }
    }
  }

  /// Wind up, dash (or leap) to the enemy, hold the blow, then hop back.
  void _poseStrike(double t) {
    const windUpEnd = .2;
    const holdEnd = .68;
    final windUp = homePosition - Vector2(facingSign * 50, 0);
    if (t < windUpEnd) {
      final p = t / windUpEnd;
      position.setFrom(homePosition + (windUp - homePosition) * p);
      _tilt = -facingSign * .2 * p;
      _scaleY -= .12 * p;
      _scaleX += .1 * p;
    } else if (t < CombatTiming.impactAt) {
      final p = Curves.easeIn.transform(
        (t - windUpEnd) / (CombatTiming.impactAt - windUpEnd),
      );
      position.setFrom(windUp + (_reach - windUp) * p);
      final height = _style == AttackStyle.leap ? 175.0 : 32.0;
      _lift = -math.sin(p * math.pi) * height;
      _tilt = facingSign * .25 * p;
      _scaleX += .15;
      _scaleY -= .08;
    } else if (t < holdEnd) {
      position.setFrom(_reach);
      _tilt = facingSign * .35;
    } else {
      final p = Curves.easeInOut.transform((t - holdEnd) / (1 - holdEnd));
      position.setFrom(_reach + (homePosition - _reach) * p);
      _lift = -math.sin(p * math.pi) * 65;
    }
  }

  /// Knockback, shudder and a white flash.
  void _updateHit() {
    final p = (1 - _elapsed / _hitSec).clamp(0.0, 1.0);
    position.x +=
        -facingSign * 65 * p +
        math.sin(_elapsed / CombatTiming.moveSec * 200) * 10 * p;
    _tilt = -facingSign * .3 * p;
    flashStrength = _elapsed < .11 ? 1 : 0;
  }

  /// Acts out a move. [onImpact] fires at the moment the blow connects.
  /// Strikes need [targetPosition], the ground position of the enemy.
  Future<void> playMove(
    AttackStyle style, {
    Vector2? targetPosition,
    VoidCallback? onImpact,
  }) {
    if (isDefeated) {
      onImpact?.call();
      return Future<void>.value();
    }
    _style = style;
    _reach = targetPosition == null
        ? homePosition.clone()
        : targetPosition - Vector2(facingSign * 100 * actorScale, 0);
    final done = _startAnim(_Anim.move);
    _onImpact = onImpact;
    return done;
  }

  Future<void> playHit() =>
      isDefeated ? Future<void>.value() : _startAnim(_Anim.hit);

  set stunned(bool value) => isStunned = value;

  Future<void> playVictory() =>
      isDefeated ? Future<void>.value() : _startAnim(_Anim.victory);

  /// Places a carried-over KO actor directly into its finished visual state.
  /// No KO animation is replayed when a new stage is constructed.
  void showDefeated() {
    _completeAnim();
    _koProgress = 1;
    isDefeated = true;
    isActiveTurn = false;
    isTargetable = false;
    isDimmed = true;
  }

  Future<void> playKo({bool knockedBack = false}) {
    isDefeated = true;
    _koProgress = 0;
    _knockedBack = knockedBack;
    return _startAnim(_Anim.ko);
  }

  void setStatusVisuals({
    required bool stunned,
    required bool burned,
    required bool shielded,
    required bool empowered,
  }) {
    isStunned = stunned;
    isBurnActive = burned;
    isShieldActive = shielded;
    isEmpowerActive = empowered;
  }

  /// Moves the spot the monster stands on. The screen calls this on every
  /// widget rebuild, including while an attack is playing, so it must not stop
  /// the current animation. [update] poses the monster around the new home.
  void setHomePosition(Vector2 value) {
    homePosition.setFrom(value);
    if (_anim == _Anim.none) {
      position.setFrom(value);
    }
  }

  @override
  void render(Canvas c) {
    super.render(c);
    if (isDefeated && _koProgress >= 1.0) {
      return;
    }
    if (_spriteImage == null) {
      _tryReadCache();
    }

    final fade = isDefeated ? 1.0 - _koProgress : 1.0;
    if (fade <= 0.01) {
      return;
    }

    // Move origin straight to the monster's EXACT foot anchor on the floor.
    // Every coordinate below is relative to (0, 0) = feet on the ground!
    c.save();
    c.translate(size.x / 2, size.y);

    final pulse = 0.5 + 0.5 * math.sin(_time * 4.8 + _phase);

    // 1. Active-turn gold ring on the ground
    if (isActiveTurn && !isDefeated) {
      final rw = (146.0 + pulse * 14.0) * actorScale;
      final rh = (34.0 + pulse * 4.0) * actorScale;
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rw, height: rh),
        Paint()..color = const Color(0xFFF7C932).withValues(alpha: 0.22 * fade),
      );
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rw, height: rh),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..color = const Color(0xFFFFE47A)
              .withValues(alpha: (0.65 + 0.30 * pulse) * fade),
      );
    }

    // 2. Targetable pulsing selection ring on the ground
    if (isTargetable && !isDefeated) {
      final tw = (158.0 + pulse * 18.0) * actorScale;
      final th = (40.0 + pulse * 5.0) * actorScale;
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: tw, height: th),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..color = const Color(0xFFFF6961)
              .withValues(alpha: (0.55 + 0.40 * pulse) * fade),
      );
    }

    final liftFactor = (1.0 + _lift / 250.0).clamp(0.5, 1.0);
    final shadowW = 132.0 * actorScale * liftFactor * _scaleX;
    final shadowH = 26.0 * actorScale * liftFactor;
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: shadowW, height: shadowH),
      Paint()
        ..color = const Color(0xFF060A14)
            .withValues(alpha: 0.45 * liftFactor * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // 4. Empower aura behind the body
    if (isEmpowerActive && !isDefeated) {
      final auraH = 190.0 * actorScale;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, -auraH * 0.46 + _lift),
          width: (155.0 + pulse * 18.0) * actorScale,
          height: auraH * 0.94 + pulse * 12.0,
        ),
        Paint()
          ..color = const Color(0xFFFFC107)
              .withValues(alpha: (0.16 + 0.12 * pulse) * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }

    // 6. Sprite body (lifted and tilted, pivoted at the feet)
    c.save();
    c.translate(0, _lift);
    c.rotate(_tilt);
    c.scale(_renderFlip * actorScale * _scaleX, actorScale * _scaleY);

    final img = _spriteImage;
    if (img != null) {
      _drawSprite(c, img, fade);
    } else {
      _drawFallbackSilhouette(c, fade);
    }
    c.restore();

    // 7. Translucent Shield energy dome overlay
    if (isShieldActive && !isDefeated) {
      final center = Offset(0, -96.0 * actorScale + _lift);
      final rect = Rect.fromCenter(
        center: center,
        width: 178.0 * actorScale,
        height: 204.0 * actorScale,
      );
      c.drawOval(
        rect,
        Paint()..color = const Color(0xFF4FC3F7).withValues(alpha: 0.14 * fade),
      );
      c.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = const Color(0xFF8EEAFF)
              .withValues(alpha: (0.55 + 0.25 * pulse) * fade),
      );
    }

    // 8. Burn rising embers
    if (isBurnActive && !isDefeated) {
      for (var i = 0; i < 4; i++) {
        final t = (_time * 1.4 + i * 0.27) % 1.0;
        final x = math.sin(_time * 4.0 + i * 2.1) * 48.0 * actorScale;
        final y = (-26.0 - t * 150.0) * actorScale + _lift;
        final r = (7.0 - t * 4.5) * actorScale;
        c.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = Color.lerp(
              const Color(0xFFFFD54F),
              const Color(0xFFFF5722),
              t,
            )!.withValues(alpha: (1.0 - t) * 0.85 * fade),
        );
      }
    }

    // 9. Stun orbiting golden stars above head
    if (isStunned && !isDefeated) {
      final headY = -205.0 * actorScale + _lift;
      for (var i = 0; i < 3; i++) {
        final a = _time * 4.2 + i * (math.pi * 2 / 3);
        final sx = math.cos(a) * 40.0 * actorScale;
        final sy = headY + math.sin(a) * 10.0 * actorScale;
        _drawMiniStar(c, Offset(sx, sy), 9.0 * actorScale, fade);
      }
    }

    c.restore();
  }
}
