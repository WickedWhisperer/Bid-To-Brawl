import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/game/monster_motion_profile.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:material_ui/material_ui.dart';

enum _AnimKind { none, lunge, cast, aoeCast, hurt, victory, ko }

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
  static const Set<String> _flyingMonsters = {'luxwing', 'vexshade'};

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
  double _phase = 0;
  double _hurtFlash = 0;
  double _koProgress = 0;
  double _castGlow = 0;
  double _aoePulse = 0;
  Color _castColor = const Color(0xFFFFD54F);

  bool _loadingSprite = false;
  ui.Image? _spriteImage;

  _AnimKind _anim = _AnimKind.none;
  double _animElapsed = 0;
  Vector2 _animStart = Vector2.zero();
  Vector2 _animTarget = Vector2.zero();
  bool _impactFired = false;
  bool _attackHeavy = false;
  bool _hurtHeavy = false;
  int _hurtCombo = 0;
  double _hurtStrength = 1;
  double _hurtDirection = 0;
  VoidCallback? _onImpact;
  Completer<void>? _animCompleter;

  // Dynamic per-frame pose offsets in foot-local space (applied before render).
  double _poseScaleX = 1;
  double _poseScaleY = 1;
  double _poseRotate = 0;
  double _hoverOffset = 0;
  double _breathPulse = 0;

  MonsterMotionProfile get _motion =>
      MonsterMotionProfile.forMonster(monsterId, isBoss: isBoss);

  bool get _isFlying => _flyingMonsters.contains(monsterId);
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

  bool get needsAnchorUpdates =>
      _anim != _AnimKind.none || (_isFlying && !isDefeated);

  Vector2 get footAnchor => position.clone();

  Vector2 _visualAnchor(double heightFactor) {
    final localY = -_scaledVisualHeight * heightFactor * _poseScaleY;
    final sinRotation = math.sin(_poseRotate);
    final cosRotation = math.cos(_poseRotate);
    return position +
        Vector2(-localY * sinRotation, _hoverOffset + localY * cosRotation);
  }

  Vector2 get centerAnchor => _visualAnchor(0.50);
  Vector2 get headAnchor => _visualAnchor(0.98);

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
    _phase = (identityHashCode(this) % 1000) / 1000 * math.pi * 2;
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

  double _easeOutCubic(double t) {
    final u = 1.0 - t;
    return 1.0 - u * u * u;
  }

  double _easeInOutSine(double t) => -(math.cos(math.pi * t) - 1.0) / 2.0;

  void _completeAnim() {
    final c = _animCompleter;
    _animCompleter = null;
    _onImpact = null;
    _anim = _AnimKind.none;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  Future<void> _startAnim(_AnimKind kind, {VoidCallback? onImpact}) {
    if (kind != _AnimKind.hurt) {
      _hurtCombo = 0;
      _hurtStrength = 1;
    }
    _completeAnim();
    position.setFrom(homePosition);
    _poseScaleX = 1;
    _poseScaleY = 1;
    _poseRotate = 0;
    _impactFired = false;
    _onImpact = onImpact;
    final c = Completer<void>();
    _anim = kind;
    _animElapsed = 0;
    _animCompleter = c;
    return c.future;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final d = dt * animSpeed.clamp(0.5, 4.0);
    _time += d;
    // Keep Flame's painter order aligned with the actor's current foot depth.
    priority = position.y.round();

    if (_hurtFlash > 0) {
      _hurtFlash = math.max(0.0, _hurtFlash - d);
      flashStrength = (_hurtFlash / CombatTiming.impactFlashSec).clamp(0.0, 1.0);
    } else {
      flashStrength = 0;
    }

    if (_castGlow > 0) {
      _castGlow = math.max(0.0, _castGlow - d / _motion.castDurationSec);
    }
    if (_aoePulse > 0) {
      _aoePulse = math.max(0.0, _aoePulse - d / 0.38);
    }

    // Each creature has its own idle rhythm even though the source art is
    // a single PNG. Keep the feet anchored while varying breath, sway and lift.
    final motion = _motion;
    final breath = math.sin(
      _time * (2 * math.pi / motion.breathPeriodSec) + _phase,
    );
    final weightShift = math.sin(_time * motion.swayFrequency + _phase);
    if (_isFlying && !isDefeated) {
      _hoverOffset = -IdleMotion.flyingLiftPx +
          math.sin(_time * motion.hoverFrequency + _phase) *
              motion.hoverAmplitude;
    } else {
      _hoverOffset =
          math.sin(_time * motion.hoverFrequency + _phase) *
          motion.groundBobPx;
    }
    // A small counter-sway keeps the breathing loop from reading as a
    // single rigid up/down pulse while preserving the family silhouette.
    _poseScaleY = 1.0 + breath * motion.breathScaleY + weightShift * 0.006;
    _poseScaleX = 1.0 - breath * motion.breathScaleX - weightShift * 0.004;
    _poseRotate = weightShift * motion.idleSway * facingSign;

    _breathPulse = breath;
    final idleHoverOffset = _hoverOffset;

    if (isStunned && !isDefeated && _anim == _AnimKind.none) {
      _poseScaleY *= 0.94;
      _poseScaleX *= 1.04;
      _poseRotate = math.sin(_time * 6.8 + _phase) * 0.065;
    }

    if (_anim == _AnimKind.none) {
      return;
    }

    _animElapsed += d;
    switch (_anim) {
      case _AnimKind.lunge:
        final power = _attackHeavy ? 1.34 : 1.0;
        // Monster-specific anticipation and travel, with a shared hit-stop
        // and return window so battle pacing remains predictable.
        final windUp = motion.windUpSec * (_attackHeavy ? 1.16 : 1.0);
        final lunge = motion.lungeSec * (_attackHeavy ? 1.08 : 1.0);
        final hold = CombatTiming.hitstopSec * (_attackHeavy ? 1.45 : 1.0);
        const ret = CombatTiming.returnSec;
        final t1 = windUp;
        final t2 = t1 + lunge;
        final t3 = t2 + hold;
        final t4 = t3 + ret;

        final windPos = _animStart +
            Vector2(-motion.windUpDistance * facingSign, 0);
        if (_animElapsed < t1) {
          final p = _easeOutCubic((_animElapsed / windUp).clamp(0.0, 1.0));
          position.setFrom(_animStart + (windPos - _animStart) * p);
          _poseScaleY = 1.0 - motion.attackSquashY * power * p;
          _poseScaleX = 1.0 + motion.attackStretchX * power * p;
          _poseRotate = -motion.attackTilt * facingSign * p;
        } else if (_animElapsed < t2) {
          final p = _easeInOutSine(((_animElapsed - t1) / lunge).clamp(0.0, 1.0));
          final travel = windPos + (_animTarget - windPos) * p;
          travel.y -= math.sin(p * math.pi) * motion.lungeArcPx * actorScale;
          position.setFrom(travel);
          _poseScaleX = 1.0 + motion.attackStretchX * power * (1 - p * 0.35);
          _poseScaleY = 1.0 - motion.attackSquashY * power * (1 - p * 0.25);
          _poseRotate = (-motion.attackTilt + motion.attackTilt * 2.0 * p) *
              facingSign;
        } else if (_animElapsed < t3) {
          position.setFrom(_animTarget);
          if (!_impactFired) {
            _impactFired = true;
            final cb = _onImpact;
            _onImpact = null;
            cb?.call();
          }
          _poseScaleX = 1.0 + motion.impactStretchX * power;
          _poseScaleY = 1.0 - motion.impactSquashY * power;
          _poseRotate = motion.impactTilt * facingSign;
        } else if (_animElapsed < t4) {
          final p = _easeOutCubic(((_animElapsed - t3) / ret).clamp(0.0, 1.0));
          position.setFrom(_animTarget + (homePosition - _animTarget) * p);
          _poseScaleX = 1.0 + motion.impactStretchX * power * (1 - p);
          _poseScaleY = 1.0 - motion.impactSquashY * power * (1 - p);
          _poseRotate = motion.impactTilt * facingSign * (1.0 - p);
        } else {
          position.setFrom(homePosition);
          _completeAnim();
        }

      case _AnimKind.cast:
        final total = motion.castDurationSec;
        if (_animElapsed < total) {
          final p = (_animElapsed / total).clamp(0.0, 1.0);
          final arc = math.sin(p * math.pi);
          _hoverOffset = idleHoverOffset - arc * motion.castLiftPx;
          _poseScaleY = 1.0 + arc * motion.castStretchY;
          _poseScaleX = 1.0 - arc * motion.castSquashX;
        } else {
          position.setFrom(homePosition);
          _completeAnim();
        }

      case _AnimKind.aoeCast:
        final total = motion.castDurationSec * 1.48;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        final windUpEnd = motion.aoeWindUpRatio;
        final impactAt = motion.aoeImpactRatio;
        final lift = motion.castLiftPx * motion.aoeLiftMultiplier;
        if (p < windUpEnd) {
          // Compress and brace before releasing the area attack.
          final wind = _easeOutCubic(p / windUpEnd);
          _hoverOffset = idleHoverOffset + wind * (motion.hurtLiftPx * 0.55);
          _poseScaleX = 1.0 + wind * 0.075;
          _poseScaleY = 1.0 - wind * 0.10;
          _poseRotate = -facingSign * wind * motion.attackTilt * 0.55;
        } else if (p < impactAt) {
          // A stronger family-shaped rise: grounded tanks heave, agile flyers soar.
          final release = _easeOutCubic(
            ((p - windUpEnd) / (impactAt - windUpEnd)).clamp(0.0, 1.0),
          );
          _hoverOffset = idleHoverOffset - release * lift;
          _poseScaleY = 1.0 + release * motion.castStretchY * 1.35;
          _poseScaleX = 1.0 - release * motion.castSquashX * 1.25;
          _poseRotate = facingSign * release * motion.attackTilt * 0.45;
        } else if (p < math.min(impactAt + 0.14, 0.94)) {
          // Hold the release long enough for the pulse and target reactions to read.
          if (!_impactFired) {
            _impactFired = true;
            _aoePulse = 1.0;
            final cb = _onImpact;
            _onImpact = null;
            cb?.call();
          }
          final impactEnd = math.min(impactAt + 0.14, 0.94);
          final settle = ((p - impactAt) / (impactEnd - impactAt))
              .clamp(0.0, 1.0);
          _hoverOffset = idleHoverOffset - lift * (1.0 - settle);
          _poseScaleX = 1.0 + motion.impactStretchX * (1.0 - settle);
          _poseScaleY = 1.0 - motion.impactSquashY * (1.0 - settle);
          _poseRotate = motion.impactTilt * facingSign * (1.0 - settle);
        } else {
          if (!_impactFired) {
            _impactFired = true;
            _aoePulse = 1.0;
            final cb = _onImpact;
            _onImpact = null;
            cb?.call();
          }
          final recovery = ((p - math.min(impactAt + 0.14, 0.94)) /
                  (1.0 - math.min(impactAt + 0.14, 0.94)))
              .clamp(0.0, 1.0);
          final settle = 1.0 - _easeOutCubic(recovery);
          _hoverOffset = idleHoverOffset - lift * 0.18 * settle;
          _poseScaleX = 1.0 + motion.impactStretchX * 0.18 * settle;
          _poseScaleY = 1.0 - motion.impactSquashY * 0.18 * settle;
          _poseRotate = motion.impactTilt * facingSign * 0.18 * settle;
          if (p >= 1.0) {
            position.setFrom(homePosition);
            _completeAnim();
          }
        }

      case _AnimKind.hurt:
        final total = motion.hurtDuration * (_hurtHeavy ? 1.18 : 1.0);
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        if (p < 0.18) {
          // A sharp contact squash makes the hit readable before recoil.
          final impact = _easeOutCubic(p / 0.18);
          _poseScaleX = 1.0 + motion.hurtImpactSquash * _hurtStrength * impact;
          _poseScaleY =
              1.0 - motion.hurtImpactSquash * 0.82 * _hurtStrength * impact;
          _poseRotate = motion.hurtTilt * _hurtDirection * 0.35 * impact;
          position.setFrom(homePosition);
        } else {
          final recovery = ((p - 0.18) / 0.82).clamp(0.0, 1.0);
          final recoil = 1.0 - _easeOutCubic(recovery);
          final heavyFactor = _hurtHeavy ? 1.42 : 1.0;
          final dist = motion.hurtDistance *
              motion.hurtKnockbackMultiplier * heavyFactor * _hurtStrength;
          final stagger = _hurtHeavy
              ? math.sin(_animElapsed * 36) * 3.5 * recoil * _hurtStrength
              : math.sin(_animElapsed * 24) * 1.2 * recoil * _hurtStrength;
          final lift = math.sin(recovery * math.pi) *
              motion.hurtLiftPx * (_hurtHeavy ? 1.25 : 1.0) * _hurtStrength;
          position.setFrom(
            homePosition + Vector2(_hurtDirection * dist * recoil + stagger, 0),
          );
          _hoverOffset = idleHoverOffset - lift;
          _poseScaleX =
              1.0 - (_hurtHeavy ? 0.13 : 0.075) * recoil * _hurtStrength;
          _poseScaleY =
              1.0 + (_hurtHeavy ? 0.12 : 0.055) * recoil * _hurtStrength;
          _poseRotate = motion.hurtTilt * _hurtDirection * recoil;
        }
        if (_animElapsed >= total) {
          position.setFrom(homePosition);
          _completeAnim();
        }

      case _AnimKind.victory:
        const total = 0.82;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        final hop = math.sin((p / 0.48).clamp(0.0, 1.0) * math.pi);
        _hoverOffset = -hop * motion.victoryHopPx;
        _poseScaleY = 1.0 + hop * motion.victoryStretchY;
        _poseScaleX = 1.0 - hop * motion.victorySquashX;
        _poseRotate = math.sin(p * math.pi * 2) * 0.035 * facingSign * (1 - p);
        if (_animElapsed >= total) {
          _completeAnim();
        }

      case _AnimKind.ko:
        const total = CombatTiming.koCollapseSec;
        _koProgress = (_animElapsed / total).clamp(0.0, 1.0);
        // Four readable beats: recoil/stagger, full fall, ground settle, fade.
        const staggerEnd = 0.16;
        const fallEnd = 0.64;
        const settleEnd = 0.82;
        final stagger = _easeOutCubic(
          (_koProgress / staggerEnd).clamp(0.0, 1.0),
        );
        final fall = _easeInOutSine(
          ((_koProgress - staggerEnd) / (fallEnd - staggerEnd))
              .clamp(0.0, 1.0),
        );
        final settle = _easeOutCubic(
          ((_koProgress - fallEnd) / (settleEnd - fallEnd))
              .clamp(0.0, 1.0),
        );
        final collapse = _koProgress < staggerEnd ? 0.0 : fall;
        final staggerKick = _koProgress < staggerEnd ? stagger : 1.0;
        position.setFrom(
          homePosition +
              Vector2(
                -facingSign * (12.0 * staggerKick + 42.0 * collapse),
                5.0 * staggerKick + 46.0 * collapse,
              ),
        );
        _poseRotate = -facingSign * (0.34 * staggerKick + 1.72 * collapse);
        _poseScaleX = 1.0 - 0.12 * staggerKick - 0.18 * collapse +
            0.045 * settle;
        _poseScaleY = 1.0 - 0.12 * staggerKick - 0.44 * collapse +
            0.055 * settle;
        if (_animElapsed >= total) {
          _koProgress = 1.0;
          _completeAnim();
        }

      case _AnimKind.none:
        break;
    }
  }

  Future<void> playAttackLunge(
    Vector2 targetPosition, {
    bool isHeavy = false,
    VoidCallback? onImpact,
  }) {
    if (isDefeated) {
      onImpact?.call();
      return Future<void>.value();
    }
    _attackHeavy = isHeavy;
    _animStart = homePosition.clone();
    final delta = targetPosition - _animStart;
    final len = delta.length;
    // Travel roughly halfway to the target instead of nearly reaching its
    // feet. This creates a visible attack advance without sprite overlap.
    final available = math.max(0.0, len - 112.0);
    final travelDistance = math.min(
      available,
      math.max(156.0, len * 0.70),
    );
    _animTarget = len > 0
        ? _animStart + delta.normalized() * travelDistance
        : _animStart.clone();
    return _startAnim(_AnimKind.lunge, onImpact: onImpact);
  }

  Future<void> playCast({Color glowColor = const Color(0xFFFFD54F)}) =>
      _playCastAs(_AnimKind.cast, glowColor);

  Future<void> playAoeCast({
    Color glowColor = const Color(0xFFFFD54F),
    VoidCallback? onImpact,
  }) => _playCastAs(_AnimKind.aoeCast, glowColor, onImpact: onImpact);

  Future<void> _playCastAs(
    _AnimKind kind,
    Color glowColor, {
    VoidCallback? onImpact,
  }) {
    _castColor = glowColor;
    _castGlow = 1.0;
    _aoePulse = 0;
    return _startAnim(kind, onImpact: onImpact);
  }

  Future<void> playHurt({
    bool isHeavy = false,
    double? sourceFacingSign,
  }) {
    if (isDefeated || _anim == _AnimKind.ko) {
      return Future<void>.value();
    }
    _hurtCombo = _anim == _AnimKind.hurt ? _hurtCombo + 1 : 1;
    _hurtStrength = comboHurtStrength(_hurtCombo);
    _hurtHeavy = isHeavy;
    _hurtDirection = sourceFacingSign ?? -facingSign;
    _hurtFlash = isHeavy ? 0.20 : 0.15;
    flashStrength = 1.0;
    return _startAnim(_AnimKind.hurt);
  }

  set stunned(bool value) => isStunned = value;

  Future<void> playVictory() {
    if (isDefeated) {
      return Future<void>.value();
    }
    return _startAnim(_AnimKind.victory);
  }

  /// Places a carried-over KO actor directly into its finished visual state.
  /// No KO animation is replayed when a new stage is constructed.
  void showDefeated() {
    _completeAnim();
    position.setFrom(homePosition);
    actorOpacity = 1;
    flashStrength = 0;
    _hurtFlash = 0;
    _castGlow = 0;
    _aoePulse = 0;
    _koProgress = 1;
    isDefeated = true;
    isActiveTurn = false;
    isTargetable = false;
    isDimmed = true;
  }

  Future<void> playKo() {
    isDefeated = true;
    _koProgress = 0;
    _hurtFlash = 0.16;
    flashStrength = 1.0;
    return _startAnim(_AnimKind.ko);
  }

  void setHomePosition(Vector2 value) {
    if (_anim == _AnimKind.ko) _koProgress = 1;
    _completeAnim();
    homePosition.setFrom(value);
    position.setFrom(value);
    _poseScaleX = 1;
    _poseScaleY = 1;
    _poseRotate = 0;
    _hoverOffset = 0;
  }

  void resetToHome() {
    _completeAnim();
    position.setFrom(homePosition);
    actorOpacity = 1;
    flashStrength = 0;
    _hurtFlash = 0;
    _castGlow = 0;
    _aoePulse = 0;
    _koProgress = 0;
    isDefeated = false;
    isStunned = false;
    isActiveTurn = false;
    isTargetable = false;
    isDimmed = false;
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

  bool containsPointLocal(Vector2 p) {
    final halfW = 86.0 * actorScale;
    final topY =
        absolutePosition.y - _scaledVisualHeight - (_isFlying ? 24.0 : 4.0);
    final bottomY = absolutePosition.y + 14.0;
    return (p.x - absolutePosition.x).abs() <= halfW &&
        p.y >= topY &&
        p.y <= bottomY;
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

    final koFade = 1.0 - ((_koProgress - 0.82) / 0.18).clamp(0.0, 1.0);
    final fade = (isDefeated ? koFade : actorOpacity).clamp(0.0, 1.0);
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

    // Layered ground shockwave: a soft inner flare and two expanding rings.
    if (_aoePulse > 0) {
      final progress = 1.0 - _aoePulse;
      c.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: (112.0 + progress * 154.0) * actorScale,
          height: (27.0 + progress * 42.0) * actorScale,
        ),
        Paint()
          ..color = _castColor.withValues(alpha: _aoePulse * 0.20 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
      for (var ring = 0; ring < 2; ring++) {
        final phase = (progress + ring * 0.22).clamp(0.0, 1.0);
        final alpha = (1.0 - phase) * _aoePulse * 0.78 * fade;
        c.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: (88.0 + phase * 196.0) * actorScale,
            height: (18.0 + phase * 52.0) * actorScale,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (6.0 - phase * 3.0) * actorScale
            ..color = _castColor.withValues(alpha: alpha),
        );
      }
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

    final liftFactor = (1.0 - (-_hoverOffset) / 90.0).clamp(0.65, 1.0);
    final shadowW =
        132.0 * actorScale * liftFactor * _poseScaleX *
        (1.0 - _breathPulse * IdleMotion.shadowScaleAmp);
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
          center: Offset(0, -auraH * 0.46 + _hoverOffset),
          width: (155.0 + pulse * 18.0) * actorScale,
          height: auraH * 0.94 + pulse * 12.0,
        ),
        Paint()
          ..color = const Color(0xFFFFC107)
              .withValues(alpha: (0.16 + 0.12 * pulse) * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }

    // 5. Cast glow halo behind sprite
    if (_castGlow > 0) {
      final radius = (95.0 + (1.0 - _castGlow) * 75.0) * actorScale;
      c.drawCircle(
        Offset(0, -98.0 * actorScale + _hoverOffset),
        radius,
        Paint()
          ..color = _castColor.withValues(alpha: _castGlow * 0.36 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }

    // 6. AOE charge: a bright rotating elemental seal and rising sparks.
    // It is drawn independently of the sprite so the stationary cast reads
    // clearly even when the monster art itself has a dark silhouette.
    if (_anim == _AnimKind.aoeCast) {
      final castProgress = (_animElapsed / (_motion.castDurationSec * 1.48))
          .clamp(0.0, 1.0);
      final charge = castProgress < _motion.aoeImpactRatio
          ? math.sin((castProgress / _motion.aoeImpactRatio) * math.pi / 2)
          : (1.0 - castProgress) * 0.35;
      final chargeStrength = charge.toDouble();
      final radius = (62.0 + chargeStrength * 34.0) * actorScale;
      final center = Offset(0, -104.0 * actorScale + _hoverOffset);
      c.drawOval(
        Rect.fromCenter(center: center, width: radius * 2.2, height: radius * .72),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * actorScale
          ..color = _castColor.withValues(alpha: (0.35 + chargeStrength * 0.55) * fade),
      );
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + _time * 2.4;
        final inner = radius * .72;
        final outer = radius * (1.05 + chargeStrength * .30);
        final start = Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner * .42,
        );
        final end = Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer * .42,
        );
        c.drawLine(
          start,
          end,
          Paint()
            ..strokeWidth = 3.0 * actorScale
            ..strokeCap = StrokeCap.round
            ..color = _castColor.withValues(alpha: chargeStrength * .82 * fade),
        );
      }
    }

    // 7. Sprite body (translated only by hover offset, pivoted at feet!)
    c.save();
    c.translate(0, _hoverOffset);
    c.rotate(_poseRotate);
    c.scale(_renderFlip * actorScale * _poseScaleX, actorScale * _poseScaleY);

    final img = _spriteImage;
    if (img != null) {
      // Two short-lived afterimages make the forward attack travel legible.
      if (_anim == _AnimKind.lunge) {
        final windUp = _motion.windUpSec * (_attackHeavy ? 1.16 : 1.0);
        final lunge = _motion.lungeSec * (_attackHeavy ? 1.08 : 1.0);
        final travelProgress = ((_animElapsed - windUp) / lunge)
            .clamp(0.0, 1.0);
        if (_animElapsed >= windUp && _animElapsed < windUp + lunge) {
          final strength = math.sin(travelProgress * math.pi).clamp(0.0, 1.0).toDouble();
          c.save();
          c.translate(-34.0, 0);
          _drawSprite(c, img, fade * strength * 0.22);
          c.restore();
          c.save();
          c.translate(-66.0, 0);
          _drawSprite(c, img, fade * strength * 0.11);
          c.restore();
        }
      }
      _drawSprite(c, img, fade);
    } else {
      _drawFallbackSilhouette(c, fade);
    }
    c.restore();

    // 7. Translucent Shield energy dome overlay
    if (isShieldActive && !isDefeated) {
      final center = Offset(0, -96.0 * actorScale + _hoverOffset);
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
        final y = (-26.0 - t * 150.0) * actorScale + _hoverOffset;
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
      final headY = -205.0 * actorScale + _hoverOffset;
      for (var i = 0; i < 3; i++) {
        final a = _time * 4.2 + i * (math.pi * 2 / 3);
        final sx = math.cos(a) * 40.0 * actorScale;
        final sy = headY + math.sin(a) * 10.0 * actorScale;
        _drawMiniStar(c, Offset(sx, sy), 9.0 * actorScale, fade);
      }
    }

    c.restore();
  }

  void _drawSprite(Canvas c, ui.Image image, double fade) {
    const maxBox = 212.0; // Sprite canvas; alpha bounds below define visible feet/head.
    final fit = math.min(maxBox / image.width, maxBox / image.height);
    final drawW = image.width * fit;
    final drawH = image.height * fit;
    final footInset = drawH * _footInsetRatio;

    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dst = Rect.fromLTWH(-drawW / 2, -drawH + footInset, drawW, drawH);

    // Base sprite
    c.drawImageRect(
      image,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, fade),
    );

    // Optional boss/elite tint (srcATop keeps transparency untouched)
    if (tintColor != null) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            tintColor!.withValues(alpha: 0.22 * fade),
            BlendMode.srcATop,
          ),
      );
    }

    // Dim non-active / untargetable units slightly
    if (isDimmed && !isTargetable && !isDefeated) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            const Color(0xFF0A1020).withValues(alpha: 0.36 * fade),
            BlendMode.srcATop,
          ),
      );
    }

    // Crisp silhouetted white hit flash
    if (flashStrength > 0.01) {
      c.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            Colors.white.withValues(
              alpha: flashStrength.clamp(0.0, 1.0) * fade,
            ),
            BlendMode.srcATop,
          ),
      );
    }
  }

  void _drawFallbackSilhouette(Canvas c, double fade) {
    final body = tintColor == null
        ? elementColor
        : Color.lerp(elementColor, tintColor, 0.30)!;
    final path = Path()
      ..moveTo(-44, -8)
      ..quadraticBezierTo(-58, -90, -34, -148)
      ..quadraticBezierTo(0, -196, 36, -148)
      ..quadraticBezierTo(58, -90, 44, -8)
      ..close();
    c.drawPath(path, Paint()..color = body.withValues(alpha: fade));
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFF09101F).withValues(alpha: fade),
    );
    if (flashStrength > 0.01) {
      c.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: flashStrength * fade),
      );
    }
  }

  void _drawMiniStar(Canvas c, Offset center, double r, double fade) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final rad = i.isEven ? r : r * 0.42;
      final a = -math.pi / 2 + i * (math.pi / 4);
      final pt = Offset(
        center.dx + math.cos(a) * rad,
        center.dy + math.sin(a) * rad,
      );
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    c.drawPath(
      p,
      Paint()..color = const Color(0xFFFFE47A).withValues(alpha: fade),
    );
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF09101F).withValues(alpha: fade),
    );
  }
}
