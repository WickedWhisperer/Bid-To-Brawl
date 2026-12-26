import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

part 'monster_actor_rendering.dart';

typedef CombatAnimationProgressCallback = void Function(double progress);

enum _AnimKind { none, lunge, leap, cast, aoeCast, hurt, victory, ko }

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
         size: Vector2(300, 320),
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

  // Opaque vertical bounds measured from the seven supplied 512px PNGs.
  // The SpriteComponent retains each full image but places its lower opaque
  // edge exactly on this actor's Flame foot anchor.
  static const Map<String, (double, double)> _spriteVerticalBounds = {
    'dreadmonarch': (99 / 512, 412 / 512),
    'luxwing': (98 / 512, 413 / 512),
    'pyroclaw': (92 / 512, 420 / 512),
    'vexshade': (90 / 512, 421 / 512),
    'tideguard': (81 / 512, 431 / 512),
    'cinderdart': (95 / 512, 416 / 512),
    'briarhide': (76 / 512, 436 / 512),
  };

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
  double _hurtFlash = 0;
  double _castGlow = 0;
  double _hoverOffset = 0;
  double _poseScaleX = 1;
  double _poseScaleY = 1;
  double _poseRotate = 0;
  Color _castColor = const Color(0xffffd54f);
  double _hurtDirection = 0;

  bool _loadingSprite = false;
  ui.Image? _spriteImage;
  SpriteComponent? _spriteComponent;
  _MonsterActorFallbackSprite? _fallbackSprite;
  _MonsterActorLayer? _backLayer;
  _MonsterActorLayer? _frontLayer;

  _AnimKind _anim = _AnimKind.none;
  double _animElapsed = 0;
  final Vector2 _animStart = Vector2.zero();
  final Vector2 _animTarget = Vector2.zero();
  bool _impactFired = false;
  bool _releaseFired = false;
  VoidCallback? _onImpact;
  VoidCallback? _onRelease;
  CombatAnimationProgressCallback? _onProgress;
  Completer<void>? _animCompleter;

  bool get _isAttacking =>
      _anim == _AnimKind.lunge ||
      _anim == _AnimKind.leap ||
      _anim == _AnimKind.cast ||
      _anim == _AnimKind.aoeCast;

  double get _renderFlip => facingSign;
  String get _imageKey {
    final raw = spritePath != null && spritePath!.isNotEmpty
        ? spritePath!
        : 'monsters/$monsterId.png';
    return raw.startsWith('assets/images/') ? raw.substring(14) : raw;
  }

  (double, double) get _spriteBounds =>
      _spriteVerticalBounds[monsterId] ?? (0.16, 0.84);

  // The compact scene uses 42% of its 720px arena for regular monsters and
  // 66% for its boss. Formation scale supplies perspective and boss emphasis.
  double get _spriteBoxSize => isBoss ? 266.0 : 302.0;
  double get _scaledVisualHeight =>
      _spriteBoxSize * (_spriteBounds.$2 - _spriteBounds.$1) * actorScale;
  double get _footInsetRatio => 1.0 - _spriteBounds.$2;

  bool get needsAnchorUpdates =>
      _anim != _AnimKind.none || _hoverOffset != 0;
  bool get isCombatAnimating => _anim != _AnimKind.none;
  String get combatAnimationName => _anim.name;
  bool get hasFiredCombatImpact => _impactFired;
  double get combatAnimationElapsed => _animElapsed;

  // Compatibility/test accessor: this is now the real Flame component
  // displacement, not a private Canvas-only translation.
  Vector2 get combatVisualOffset => position - homePosition;

  @visibleForTesting
  SpriteComponent? get spriteComponentForTesting => _spriteComponent;

  @visibleForTesting
  bool get hasLoadedMonsterSprite => _spriteComponent?.sprite != null;

  Vector2 get footAnchor => position.clone();

  Vector2 _visualAnchor(double heightFactor) {
    final localY = -_scaledVisualHeight * heightFactor * _poseScaleY;
    final sinRotation = math.sin(_poseRotate);
    final cosRotation = math.cos(_poseRotate);
    return footAnchor +
        Vector2(-localY * sinRotation, _hoverOffset + localY * cosRotation);
  }

  // The compact renderer places combat effects at one quarter of sprite size
  // above the feet; keep that anchor independent from transparent PNG padding.
  Vector2 get centerAnchor =>
      footAnchor +
      Vector2(0, -_spriteBoxSize * actorScale * 0.25 + _hoverOffset);
  Vector2 get headAnchor => _visualAnchor(0.98);

  static Color? parseTint(String? value) {
    if (value == null) return null;
    try {
      var raw = value.trim().replaceFirst('#', '');
      if (raw.startsWith('0x')) raw = raw.substring(2);
      final parsed = int.parse(raw, radix: 16);
      return Color(raw.length <= 6 ? 0xff000000 | parsed : parsed);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await _ensureSpriteLoaded();

    _backLayer = _MonsterActorLayer(
      this,
      foreground: false,
      layerPriority: 0,
    );
    await add(_backLayer!);

    final spriteImage = _spriteImage;
    if (spriteImage != null) {
      _spriteComponent = SpriteComponent(
        sprite: Sprite(spriteImage),
        position: Vector2(size.x / 2, size.y),
        size: Vector2.all(_spriteBoxSize),
        anchor: Anchor.bottomCenter,
        priority: 1,
      );
      await add(_spriteComponent!);
    } else {
      _fallbackSprite = _MonsterActorFallbackSprite(
        this,
        layerPriority: 1,
      );
      await add(_fallbackSprite!);
    }

    _frontLayer = _MonsterActorLayer(
      this,
      foreground: true,
      layerPriority: 2,
    );
    await add(_frontLayer!);
    _syncSpriteHierarchy();
  }

  @override
  void onMount() {
    super.onMount();
    if (_spriteImage == null) {
      _tryReadCache();
      if (_spriteImage == null && !_loadingSprite) {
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
    if (_spriteImage != null || _loadingSprite) return;
    _loadingSprite = true;
    try {
      _spriteImage = await Flame.images.load(_imageKey);
    } on Object {
      // The mounted hierarchy has a simple fallback if an image is missing.
    } finally {
      _loadingSprite = false;
    }
  }

  void _setVisualPosition(Vector2 worldPosition) {
    // Move the actual PositionComponent. All mounted children inherit this
    // transform from Flame; there is no separately painted visual offset.
    position.setFrom(worldPosition);
    _refreshPriority();
  }

  void _refreshPriority() {
    priority = _isAttacking
        ? 9000 + position.y.round()
        : position.y.round();
  }

  ColorFilter? _spriteColorFilter() {
    var factor = 1.0;
    final offsets = <double>[0, 0, 0];

    void overlay(Color color, double alpha) {
      final keep = 1 - alpha;
      offsets[0] = offsets[0] * keep + color.r * 255 * alpha;
      offsets[1] = offsets[1] * keep + color.g * 255 * alpha;
      offsets[2] = offsets[2] * keep + color.b * 255 * alpha;
      factor *= keep;
    }

    if (tintColor != null) {
      overlay(tintColor!, 0.22);
    }
    if (isDimmed && !isTargetable && !isDefeated) {
      overlay(const Color(0xff0a1020), 0.36);
    }
    if (flashStrength > 0.01) {
      overlay(const Color(0xffffffff), flashStrength.clamp(0.0, 1.0));
    }
    if (factor >= 0.999999) return null;

    return ColorFilter.matrix(<double>[
      factor, 0, 0, 0, offsets[0],
      0, factor, 0, 0, offsets[1],
      0, 0, factor, 0, offsets[2],
      0, 0, 0, 1, 0,
    ]);
  }

  void _syncSpriteHierarchy() {
    final inset = _spriteBoxSize * _footInsetRatio * actorScale;
    final localSpritePosition = Vector2(
      size.x / 2,
      size.y + inset * _poseScaleY + _hoverOffset,
    );
    final spriteScale = Vector2(
      _renderFlip * actorScale * _poseScaleX,
      actorScale * _poseScaleY,
    );
    final fade = _renderOpacity;

    final sprite = _spriteComponent;
    if (sprite != null) {
      sprite
        ..position.setFrom(localSpritePosition)
        ..scale.setFrom(spriteScale)
        ..angle = _poseRotate
        ..paint.color = Color.fromRGBO(255, 255, 255, fade)
        ..paint.colorFilter = _spriteColorFilter();
    }

    final fallback = _fallbackSprite;
    if (fallback != null) {
      fallback
        ..position.setFrom(localSpritePosition)
        ..scale.setFrom(spriteScale)
        ..angle = _poseRotate
        ..opacity = fade
        ..flashStrength = flashStrength;
    }
  }

  double get _renderOpacity => actorOpacity.clamp(0.0, 1.0);

  void _completeAnim() {
    final completer = _animCompleter;
    final progress = _onProgress;
    _animCompleter = null;
    _onImpact = null;
    _onRelease = null;
    _onProgress = null;
    _anim = _AnimKind.none;
    progress?.call(1);
    _refreshPriority();
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Future<void> _startAnim(
    _AnimKind kind, {
    VoidCallback? onImpact,
    VoidCallback? onRelease,
    CombatAnimationProgressCallback? onProgress,
  }) {
    _completeAnim();
    position.setFrom(homePosition);
    _hoverOffset = 0;
    _poseScaleX = 1;
    _poseScaleY = 1;
    _poseRotate = 0;
    _impactFired = false;
    _releaseFired = false;
    _onImpact = onImpact;
    _onRelease = onRelease;
    _onProgress = onProgress;
    final completer = Completer<void>();
    _anim = kind;
    _animElapsed = 0;
    _animCompleter = completer;
    _refreshPriority();
    _syncSpriteHierarchy();
    return completer.future;
  }

  @override
  void update(double dt) {
    final elapsed = dt * animSpeed.clamp(0.5, 4.0);
    _time += elapsed;

    if (_hurtFlash > 0) {
      _hurtFlash = math.max(0.0, _hurtFlash - elapsed);
      flashStrength = (_hurtFlash / CombatTiming.impactFlashSec)
          .clamp(0.0, 1.0);
    } else {
      flashStrength = 0;
    }
    if (_castGlow > 0) {
      _castGlow = math.max(0.0, _castGlow - elapsed / 1.1);
    }

    // Exact compact idle loop: a two-second sinusoid with small squash and
    // stretch; all monsters share it rather than using competing profiles.
    final idleWave = math.sin(_time * math.pi + homePosition.y);
    _poseScaleX = 1 - idleWave * 0.015;
    _poseScaleY = 1 + idleWave * 0.03;
    _poseRotate = 0;
    _hoverOffset = 0;

    if (_anim == _AnimKind.none) {
      _syncSpriteHierarchy();
      super.update(dt);
      return;
    }

    _animElapsed += elapsed;
    final timelineProgress = (_animElapsed / 1.1).clamp(0.0, 1.0);
    _onProgress?.call(timelineProgress);

    switch (_anim) {
      case _AnimKind.lunge:
      case _AnimKind.leap:
        // The compact ZIP is the single combat specification:
        // 0-.20 wind-up, .20-.50 travel, .50-.68 hit hold, .68-1 recovery.
        const windUp = 1.1 * 0.20;
        const travelDuration = 1.1 * 0.30;
        const impactHold = 1.1 * 0.18;
        const returnDuration = 1.1 * 0.32;
        const impactAt = windUp + travelDuration;
        const returnAt = impactAt + impactHold;
        const total = windUp + travelDuration + impactHold + returnDuration;
        final windPosition = _animStart + Vector2(-30 * facingSign, 0);

        if (_animElapsed >= impactAt && !_impactFired) {
          _impactFired = true;
          final callback = _onImpact;
          _onImpact = null;
          callback?.call();
        }

        if (_animElapsed < windUp) {
          final p = (_animElapsed / windUp).clamp(0.0, 1.0);
          _setVisualPosition(
            _animStart + (windPosition - _animStart) * p,
          );
          _poseScaleY = 1 + idleWave * 0.03 - 0.12 * p;
          _poseScaleX = 1 - idleWave * 0.015 + 0.10 * p;
          _poseRotate = -facingSign * 0.20 * p;
          _hoverOffset = 0;
        } else if (_animElapsed < impactAt) {
          final p = Curves.easeIn.transform(
            ((_animElapsed - windUp) / travelDuration).clamp(0.0, 1.0),
          );
          final travel = windPosition + (_animTarget - windPosition) * p;
          final arcHeight = _anim == _AnimKind.leap
              ? virtualHeight * 0.35
              : 20.0;
          _setVisualPosition(travel);
          _hoverOffset = -math.sin(p * math.pi) * arcHeight;
          _poseScaleX = 1 - idleWave * 0.015 + 0.15;
          _poseScaleY = 1 + idleWave * 0.03 - 0.08;
          _poseRotate = facingSign * 0.25 * p;
        } else if (_animElapsed < returnAt) {
          _setVisualPosition(_animTarget);
          _hoverOffset = 0;
          _poseRotate = facingSign * 0.35;
        } else if (_animElapsed < total) {
          final p = Curves.easeInOut.transform(
            ((_animElapsed - returnAt) / returnDuration).clamp(0.0, 1.0),
          );
          _setVisualPosition(
            _animTarget + (homePosition - _animTarget) * p,
          );
          _hoverOffset = -math.sin(p * math.pi) * 40;
        } else {
          _setVisualPosition(homePosition);
          _hoverOffset = 0;
          _poseScaleX = 1;
          _poseScaleY = 1;
          _poseRotate = 0;
          _completeAnim();
        }

      case _AnimKind.cast:
        const total = 1.1;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        final arc = math.sin(math.min(1.0, p / 0.8) * math.pi);
        _hoverOffset = -arc * 30;
        _poseScaleY = 1 + idleWave * 0.03 + arc * 0.12;
        _poseScaleX = 1 - idleWave * 0.015 + arc * 0.12;
        if (p > 0.4 && p < 0.6) {
          _setVisualPosition(homePosition + Vector2(facingSign * 25, 0));
        } else {
          _setVisualPosition(homePosition);
        }
        if (!_impactFired && p >= 0.5) {
          _impactFired = true;
          final callback = _onImpact;
          _onImpact = null;
          callback?.call();
        }
        if (_animElapsed >= total) {
          _setVisualPosition(homePosition);
          _hoverOffset = 0;
          _poseScaleX = 1;
          _poseScaleY = 1;
          _completeAnim();
        }

      case _AnimKind.aoeCast:
        const total = 1.1;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        if (!_releaseFired && p >= 0.25) {
          _releaseFired = true;
          final callback = _onRelease;
          _onRelease = null;
          callback?.call();
        }
        final arc = math.sin(math.min(1.0, p / 0.8) * math.pi);
        _hoverOffset = -arc * 30;
        _poseScaleX = 1 - idleWave * 0.015 + arc * 0.12;
        _poseScaleY = 1 + idleWave * 0.03 + arc * 0.12;
        if (p > 0.4 && p < 0.6) {
          _setVisualPosition(homePosition + Vector2(facingSign * 25, 0));
        } else {
          _setVisualPosition(homePosition);
        }
        if (!_impactFired && p >= 0.5) {
          _impactFired = true;
          final callback = _onImpact;
          _onImpact = null;
          callback?.call();
        }
        if (_animElapsed >= total) {
          _setVisualPosition(homePosition);
          _hoverOffset = 0;
          _poseScaleX = 1;
          _poseScaleY = 1;
          _completeAnim();
        }

      case _AnimKind.hurt:
        const total = 0.33;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        final recoil = 1 - p;
        final timelineT = 0.5 + p * 0.3;
        final stagger = math.sin(timelineT * 200) * 6 * recoil;
        _setVisualPosition(
          homePosition + Vector2(_hurtDirection * 40 * recoil + stagger, 0),
        );
        _hoverOffset = 0;
        _poseRotate = 0.30 * _hurtDirection * recoil;
        if (_animElapsed >= total) {
          _setVisualPosition(homePosition);
          _poseRotate = 0;
          _completeAnim();
        }

      case _AnimKind.victory:
        // The ZIP contains no victory choreography; preserve the existing
        // small victory hop as a separate end-of-battle presentation.
        const total = 0.82;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        final hop = math.sin((p / 0.48).clamp(0.0, 1.0) * math.pi);
        _hoverOffset = -hop * 21;
        _poseScaleY = 1 + hop * 0.13;
        _poseScaleX = 1 - hop * 0.06;
        _poseRotate =
            math.sin(p * math.pi * 2) * 0.035 * facingSign * (1 - p);
        if (_animElapsed >= total) {
          _hoverOffset = 0;
          _poseScaleX = 1;
          _poseScaleY = 1;
          _poseRotate = 0;
          _completeAnim();
        }

      case _AnimKind.ko:
        // Compact KO: the whole sprite fades and slides down by 30% over 700ms.
        const total = 0.7;
        final p = (_animElapsed / total).clamp(0.0, 1.0);
        actorOpacity = 1 - p;
        final koSlide = _spriteBoxSize * actorScale * 0.3;
        _setVisualPosition(homePosition + Vector2(0, koSlide * p));
        _hoverOffset = 0;
        _poseRotate = 0;
        if (_animElapsed >= total) {
          actorOpacity = 0;
          final koSlide = _spriteBoxSize * actorScale * 0.3;
          _setVisualPosition(homePosition + Vector2(0, koSlide));
          _completeAnim();
        }

      case _AnimKind.none:
        break;
    }

    _syncSpriteHierarchy();
    super.update(dt);
  }

  Future<void> playAttackLunge(
    Vector2 targetPosition, {
    bool isHeavy = false,
    VoidCallback? onImpact,
    CombatAnimationProgressCallback? onProgress,
  }) {
    if (isDefeated) {
      onImpact?.call();
      onProgress?.call(1);
      return Future<void>.value();
    }
    _animStart.setFrom(homePosition);
    // Compact battle.dart stops at the target's horizontal centre minus
    // 55% of attacker width and adopts the target's foot-anchor height.
    _animTarget.setValues(
      targetPosition.x - facingSign * _spriteBoxSize * actorScale * 0.55,
      targetPosition.y,
    );
    return _startAnim(
      isHeavy ? _AnimKind.leap : _AnimKind.lunge,
      onImpact: onImpact,
      onProgress: onProgress,
    );
  }

  Future<void> playCast({
    Color glowColor = const Color(0xffffd54f),
    VoidCallback? onImpact,
  }) => _playCastAs(_AnimKind.cast, glowColor, onImpact: onImpact);

  Future<void> playAoeCast({
    Color glowColor = const Color(0xffffd54f),
    VoidCallback? onImpact,
    VoidCallback? onRelease,
    CombatAnimationProgressCallback? onProgress,
  }) => _playCastAs(
    _AnimKind.aoeCast,
    glowColor,
    onImpact: onImpact,
    onRelease: onRelease,
    onProgress: onProgress,
  );

  Future<void> _playCastAs(
    _AnimKind kind,
    Color glowColor, {
    VoidCallback? onImpact,
    VoidCallback? onRelease,
    CombatAnimationProgressCallback? onProgress,
  }) {
    _castColor = glowColor;
    _castGlow = 1;
    return _startAnim(
      kind,
      onImpact: onImpact,
      onRelease: onRelease,
      onProgress: onProgress,
    );
  }

  double get aoeProjectileFlightSec => 1.1 * (0.50 - 0.25);

  Future<void> playHurt({
    bool isHeavy = false,
    double? sourceFacingSign,
  }) {
    if (isDefeated || _anim == _AnimKind.ko) {
      return Future<void>.value();
    }
    // Recoil is away from the attacking direction.
    _hurtDirection = sourceFacingSign ?? -facingSign;
    _hurtFlash = CombatTiming.impactFlashSec;
    flashStrength = 1;
    return _startAnim(_AnimKind.hurt);
  }

  set stunned(bool value) => isStunned = value;

  Future<void> playVictory() {
    if (isDefeated) return Future<void>.value();
    return _startAnim(_AnimKind.victory);
  }

  void showDefeated() {
    _completeAnim();
    position.setFrom(homePosition);
    actorOpacity = 0;
    flashStrength = 0;
    _hurtFlash = 0;
    _castGlow = 0;
    isDefeated = true;
    isActiveTurn = false;
    isTargetable = false;
    isDimmed = true;
    _syncSpriteHierarchy();
  }

  Future<void> playKo() {
    isDefeated = true;
    actorOpacity = 1;
    _hurtFlash = 0.16;
    flashStrength = 1;
    return _startAnim(_AnimKind.ko);
  }

  void setHomePosition(Vector2 value) {
    _completeAnim();
    homePosition.setFrom(value);
    position.setFrom(value);
    _hoverOffset = 0;
    _poseScaleX = 1;
    _poseScaleY = 1;
    _poseRotate = 0;
    _refreshPriority();
    _syncSpriteHierarchy();
  }

  void resetToHome() {
    _completeAnim();
    position.setFrom(homePosition);
    actorOpacity = 1;
    flashStrength = 0;
    _hurtFlash = 0;
    _castGlow = 0;
    _hoverOffset = 0;
    _poseScaleX = 1;
    _poseScaleY = 1;
    _poseRotate = 0;
    isDefeated = false;
    isStunned = false;
    isActiveTurn = false;
    isTargetable = false;
    isDimmed = false;
    _refreshPriority();
    _syncSpriteHierarchy();
  }

  void setStatusVisuals({
    bool? stunned,
    bool? burned,
    bool? shielded,
    bool? empowered,
  }) {
    if (stunned != null) isStunned = stunned;
    if (burned != null) isBurnActive = burned;
    if (shielded != null) isShieldActive = shielded;
    if (empowered != null) isEmpowerActive = empowered;
  }

  bool containsPointLocal(Vector2 point) {
    final halfWidth = 151.0 * actorScale;
    final top = absolutePosition.y - _scaledVisualHeight - (_hoverOffset < 0 ? 24 : 4);
    final bottom = absolutePosition.y + 14;
    return (point.x - absolutePosition.x).abs() <= halfWidth &&
        point.y >= top &&
        point.y <= bottom;
  }
}
