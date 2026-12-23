import 'dart:async';
import 'dart:async' as async;
import 'dart:math' as math;
import 'dart:ui';

import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/game/battle_formation.dart';
import 'package:bid_to_brawl/game/components/arena_background.dart';
import 'package:bid_to_brawl/game/components/combat_attack_effect.dart';
import 'package:bid_to_brawl/game/components/damage_popup.dart';
import 'package:bid_to_brawl/game/components/monster_actor.dart';
import 'package:bid_to_brawl/game/components/vfx_burst.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Overlay-ready projection of one actor's foot and head positions.
@immutable
class UnitAnchorProjection {
  const UnitAnchorProjection({
    required this.instanceId,
    required this.footScreenPos,
    required this.headScreenPos,
    required this.scale,
    required this.isAlive,
    required this.isBoss,
  });
  final String instanceId;
  final Offset footScreenPos;
  final Offset headScreenPos;
  final double scale;
  final bool isAlive;
  final bool isBoss;
}

/// Flame root coordinating arena presentation, actors, effects,
/// and battle events.
class BidToBrawlGame extends FlameGame with TapCallbacks {
  BidToBrawlGame({
    required this._backgroundId,
    this._arenaTintColor,
    this._initialUnits,
    double animSpeed = 1,
    this.audioService,
    this.idleBackdropMode = false,
    this._previewMonsters,
    this.onUnitTapped,
    this.onSkillBannerChanged,
    this.onVisualStateDirty,
    this.onBattleEnded,
  }) : _animSpeed = animSpeed.clamp(.5, 4).toDouble();

  factory BidToBrawlGame.idleBackdrop({
    required List<MonsterDef> previewMonsters,
    String backgroundId = 'dawn_meadow',
    double animSpeed = 1,
  }) => BidToBrawlGame(
    backgroundId: backgroundId,
    previewMonsters: previewMonsters,
    animSpeed: animSpeed,
    idleBackdropMode: true,
  );

  final bool idleBackdropMode;
  final AudioService? audioService;
  final void Function(String instanceId)? onUnitTapped;
  final void Function(String? moveName, ElementType? element, String? subtitle)?
  onSkillBannerChanged;
  final void Function(String unitId)? onVisualStateDirty;
  final void Function(BattleEnded event)? onBattleEnded;
  final ValueNotifier<Map<String, UnitAnchorProjection>> unitAnchorsNotifier =
      ValueNotifier({});
  final ValueNotifier<bool> isAnimatingNotifier = ValueNotifier(false);
  final Map<String, MonsterActor> _actors = {};
  final Map<String, BattleUnit> _units = {};
  final List<BattleUnit>? _initialUnits;
  final List<MonsterDef>? _previewMonsters;
  String _backgroundId;
  final Color? _arenaTintColor;
  late final ArenaBackground arenaBackground;
  late final PositionComponent worldContainer;
  double _animSpeed;
  double _worldScale = 1;
  double _worldWidth = virtualWidth;
  final Map<String, Vector2> _formationPositions = {};
  Vector2 _worldOffset = Vector2.zero();
  Vector2 _shakeOffset = Vector2.zero();
  bool _anchorsWereDynamic = false;
  async.Timer? _shakeTimer;
  int _generation = 0;
  bool _disposed = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    arenaBackground = ArenaBackground(
      backgroundId: _backgroundId,
      animSpeed: _animSpeed,
      tintOverlayColor: _arenaTintColor,
    );
    arenaBackground.size = size.clone();
    await add(arenaBackground);
    worldContainer = PositionComponent(
      size: Vector2(_worldWidth, virtualHeight),
    )
      ..position = _worldOffset
      ..scale = Vector2.all(_worldScale);
    await add(worldContainer);
    if (_initialUnits != null) {
      await loadUnits(_initialUnits);
    } else if (_previewMonsters != null) {
      final defs = _previewMonsters.take(6).toList();
      for (var i = 0; i < defs.length; i++) {
        final team = i < 3 ? 0 : 1;
        final teamStart = team * 3;
        final teamRoster = defs.skip(teamStart).take(3).toList();
        final slot = BattleFormation.slotFor(
          team: team,
          index: i - teamStart,
          count: teamRoster.length,
          hasBoss: teamRoster.any((monster) => monster.isBoss),
          isBoss: defs[i].isBoss,
        );
        final actor = MonsterActor.fromDef(
          defs[i],
          team: team,
          scale: slot.scale,
          position: _adaptPosition(slot.position),
        );
        actor.animSpeed = _animSpeed;
        actor.isActiveTurn = false;
        final id = 'preview_${i}_${defs[i].id}';
        _actors[id] = actor;
        _formationPositions[id] = slot.position.clone();
        actor.priority = actor.position.y.round();
        await worldContainer.add(actor);
      }
      _publishAnchors();
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) {
      arenaBackground.size = size.clone();
    }
    _worldScale = math.max(
      .0001,
      math.min(size.x / virtualWidth, size.y / virtualHeight),
    );
    _worldWidth = size.x / _worldScale;
    _worldOffset = Vector2(
      (size.x - _worldWidth * _worldScale) / 2,
      (size.y - virtualHeight * _worldScale) / 2,
    );
    if (isLoaded) {
      worldContainer
        ..size = Vector2(_worldWidth, virtualHeight)
        ..position = _worldOffset + _shakeOffset * _worldScale
        ..scale = Vector2.all(_worldScale);
      for (final entry in _actors.entries) {
        final base = _formationPositions[entry.key];
        if (base != null) {
          entry.value.setHomePosition(_adaptPosition(base));
        }
      }
    }
    _publishAnchors();
  }

  Vector2 _adaptPosition(Vector2 base) => BattleFormation.adaptToViewport(
    base,
    viewportSize: size,
    worldScale: _worldScale,
    backgroundId: _backgroundId,
  );

  Future<void> setArena(String backgroundId, {Color? tintOverlayColor}) async {
    _backgroundId = backgroundId;
    arenaBackground.setBiome(backgroundId, tintOverlayColor: tintOverlayColor);
    for (final entry in _actors.entries) {
      final base = _formationPositions[entry.key];
      if (base != null) {
        entry.value.setHomePosition(_adaptPosition(base));
      }
    }
    _publishAnchors();
  }

  Future<void> loadUnits(List<BattleUnit> units) async {
    for (final actor in _actors.values.toList()) {
      actor.removeFromParent();
    }
    _actors.clear();
    _formationPositions.clear();
    _units.clear();
    for (var team = 0; team < 2; team++) {
      final roster = units.where((u) => u.team == team).toList()
        ..sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
      final hasBoss = roster.any((unit) => unit.isBoss);
      for (var i = 0; i < roster.length; i++) {
        final unit = roster[i];
        final slot = BattleFormation.slotFor(
          team: team,
          index: i,
          count: roster.length,
          hasBoss: hasBoss,
          isBoss: unit.isBoss,
        );
        final actor = MonsterActor.fromDef(
          unit.monsterDef,
          position: _adaptPosition(slot.position),
          team: unit.team,
          scale: unit.scale * slot.scale,
          isBoss: unit.isBoss,
          tintHex: unit.tintHex,
        );
        actor.animSpeed = _animSpeed;
        if (!unit.isAlive) {
          actor.showDefeated();
        }
        actor.priority = actor.position.y.round();
        _actors[unit.instanceId] = actor;
        _formationPositions[unit.instanceId] = slot.position.clone();
        _units[unit.instanceId] = unit;
        await worldContainer.add(actor);
      }
    }
    _publishAnchors();
  }

  void setAnimSpeed(double speed) {
    _animSpeed = speed.clamp(.5, 4).toDouble();
    arenaBackground.animSpeed = _animSpeed;
    for (final actor in _actors.values) {
      actor.animSpeed = _animSpeed;
    }
  }

  void _publishAnchors() {
    if (_disposed || unitAnchorsNotifier.value.isEmpty && _actors.isEmpty) {
      return;
    }
    final next = <String, UnitAnchorProjection>{};
    for (final entry in _actors.entries) {
      final actor = entry.value;
      final foot = actor.footAnchor;
      final head = actor.headAnchor;
      Offset project(Vector2 p) => Offset(
        _worldOffset.x + (p.x + _shakeOffset.x) * _worldScale,
        _worldOffset.y + (p.y + _shakeOffset.y) * _worldScale,
      );
      next[entry.key] = UnitAnchorProjection(
        instanceId: entry.key,
        footScreenPos: project(foot),
        headScreenPos: project(head),
        scale: actor.actorScale * _worldScale,
        isAlive: !actor.isDefeated && (_units[entry.key]?.isAlive ?? true),
        isBoss: actor.isBoss,
      );
    }
    unitAnchorsNotifier.value = Map.unmodifiable(next);
  }

  @override
  void update(double dt) {
    super.update(dt);
    final anchorsDynamic = _actors.values.any(
      (actor) => actor.needsAnchorUpdates,
    );
    if (_shakeOffset.x != 0 ||
        _shakeOffset.y != 0 ||
        anchorsDynamic ||
        _anchorsWereDynamic) {
      _publishAnchors();
    }
    _anchorsWereDynamic = anchorsDynamic;
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    if (idleBackdropMode || isAnimatingNotifier.value || onUnitTapped == null) {
      return;
    }
    final tap = (event.localPosition - _worldOffset) / _worldScale;
    final hasTargets = _actors.values.any(
      (a) => a.isTargetable && !a.isDefeated,
    );
    final hits = _actors.entries.where((e) {
      final actor = e.value;
      final foot = actor.position;
      final hit =
          (tap.x - foot.x).abs() <= actor.size.x * actor.actorScale * .48 &&
          tap.y <= foot.y &&
          tap.y >= foot.y - actor.size.y * actor.actorScale;
      return !actor.isDefeated && (!hasTargets || actor.isTargetable) && hit;
    }).toList()..sort((a, b) => b.value.priority.compareTo(a.value.priority));
    if (hits.isNotEmpty) {
      onUnitTapped!(hits.first.key);
    }
  }

  void highlightValidTargets(List<String> targetIds, {bool dimOthers = true}) {
    final ids = targetIds.toSet();
    for (final entry in _actors.entries) {
      final alive = !entry.value.isDefeated;
      entry.value.isTargetable = alive && ids.contains(entry.key);
      entry.value.isDimmed = alive && dimOthers && !ids.contains(entry.key);
    }
  }

  void clearHighlights() {
    for (final actor in _actors.values) {
      actor.isTargetable = false;
      actor.isDimmed = false;
    }
  }

  void setActiveUnit(String? instanceId) {
    for (final e in _actors.entries) {
      e.value.isActiveTurn = !idleBackdropMode && e.key == instanceId;
    }
  }

  void syncUnitStatuses(BattleUnit unit) {
    final actor = _actors[unit.instanceId];
    if (actor == null) {
      return;
    }
    _units[unit.instanceId] = unit;
    actor.setStatusVisuals(
      stunned: unit.stunTurns > 0,
      burned: unit.burnTurns > 0,
      shielded: unit.shield > 0,
      empowered: unit.empowerTurns > 0,
    );
    _publishAnchors();
  }

  void triggerScreenShake({double intensity = 6, double duration = .16}) {
    _shakeTimer?.cancel();
    final total = duration / _animSpeed;
    final started = DateTime.now();
    _shakeTimer = async.Timer.periodic(const Duration(milliseconds: 16), (
      timer,
    ) {
      if (_disposed || !isLoaded) {
        timer.cancel();
        return;
      }
      final t =
          DateTime.now().difference(started).inMicroseconds / 1000000 / total;
      if (t >= 1) {
        _shakeOffset = Vector2.zero();
        worldContainer.position = _worldOffset;
        _publishAnchors();
        timer.cancel();
        return;
      }
      final decay = (1 - t) * intensity;
      _shakeOffset = Vector2(
        math.sin(t * math.pi * 10) * decay,
        math.cos(t * math.pi * 8) * decay * .55,
      );
      worldContainer.position = _worldOffset + _shakeOffset * _worldScale;
      _publishAnchors();
    });
  }

  void abortPlayback() {
    _generation++;
  }

  bool _valid(int generation) => generation == _generation && !_disposed;
  Future<void> _pause(int ms, int generation) async {
    var remaining = (ms / _animSpeed).round();
    while (remaining > 0 && _valid(generation)) {
      final step = math.min(remaining, 16);
      await Future<void>.delayed(Duration(milliseconds: step));
      remaining -= step;
    }
  }

  void _safePlaySfx(SfxId id) {
    unawaited(
      audioService?.playSfx(id) ??
          Future<void>.value(),
    );
  }

  Future<void> playEvents(List<BattleEvent> events) async {
    final generation = ++_generation;
    isAnimatingNotifier.value = true;
    try {
      for (var i = 0; i < events.length && _valid(generation);) {
        final event = events[i++];
        if (event is MoveUsed) {
          final group = <BattleEvent>[];
          while (i < events.length &&
              events[i] is! MoveUsed &&
              events[i] is! TurnStarted &&
              events[i] is! RoundStarted &&
              events[i] is! UnitRecharged &&
              events[i] is! BurnTicked &&
              events[i] is! UnitStunned &&
              events[i] is! BattleEnded) {
            group.add(events[i++]);
          }
          await _playMove(event, group, generation);
          continue;
        }
        if (event is RoundStarted) {
          clearHighlights();
          await _pause(120, generation);
        } else if (event is TurnStarted) {
          setActiveUnit(event.unitId);
          onVisualStateDirty?.call(event.unitId);
          await _pause(140, generation);
        } else if (event is BurnTicked) {
          _safePlaySfx(SfxId.statusBurn);
          _spawnStatus(
            event.unitId,
            StatusType.burn,
            '-${event.damage} BURN',
            DamagePopupStyle.burn,
          );
          final actor = _actors[event.unitId];
          if (actor != null) {
            unawaited(actor.playHurt());
          }
          await _pause(280, generation);
          onVisualStateDirty?.call(event.unitId);
        } else if (event is UnitStunned) {
          _safePlaySfx(SfxId.statusStun);
          final actor = _actors[event.unitId];
          if (actor != null) {
            actor.stunned = true;
          }
          _popup(event.unitId, 'STUNNED!', DamagePopupStyle.stun);
          await _pause(420, generation);
          onVisualStateDirty?.call(event.unitId);
        } else if (event is UnitRecharged) {
          setActiveUnit(event.unitId);
          _safePlaySfx(SfxId.recharge);
          final a = _actors[event.unitId];
          if (a != null) {
            _effect(VfxBurst.recharge(a.centerAnchor, animSpeed: _animSpeed));
            _popup(
              event.unitId,
              '+${event.restored} STAM',
              DamagePopupStyle.stamina,
            );
            await a.playCast(glowColor: const Color(0xff29b6f6));
          }
          onVisualStateDirty?.call(event.unitId);
        } else if (event is UnitKO) {
          await _playKo(event.unitId, generation);
        } else if (event is BattleEnded) {
          await _pause(450, generation);
          if (_valid(generation)) {
            setActiveUnit(null);
            clearHighlights();
            final victors = _units.entries
                .where((entry) =>
                    entry.value.team == event.winnerTeam && entry.value.isAlive)
                .map((entry) => _actors[entry.key])
                .whereType<MonsterActor>()
                .toList();
            await Future.wait(victors.map((actor) => actor.playVictory()));
            if (_valid(generation)) {
              onBattleEnded?.call(event);
            }
          }
        }
      }
    } finally {
      if (_valid(generation)) {
        isAnimatingNotifier.value = false;
      }
    }
  }

  Future<void> _playMove(
    MoveUsed move,
    List<BattleEvent> group,
    int generation,
  ) async {
    clearHighlights();
    final damages = group.whereType<DamageDealt>().toList();
    final isHeavyAttack = _heavyAttackMoveIds.contains(move.moveId);
    final isSpecialAttack = _specialAttackMoveIds.contains(move.moveId);
    final isAoeAttack = _aoeAttackMoveIds.contains(move.moveId) ||
        damages.map((d) => d.targetId).toSet().length > 1;
    final subtitle = isAoeAttack
        ? 'AOE'
        : move.element.label.toUpperCase();
    onSkillBannerChanged?.call(move.moveName, move.element, subtitle);
    final actor = _actors[move.actorId];
    if (damages.isNotEmpty && actor != null) {
      if (!isAoeAttack) {
        final target = _actors[damages.first.targetId];
        unawaited(audioService?.playMonsterAttack(
          actor.monsterId,
          heavy: isHeavyAttack,
        ) ?? Future<void>.value());
        unawaited(audioService?.playMonsterVoice(
          actor.monsterId,
          heavy: isHeavyAttack,
          aoe: false,
        ) ?? Future<void>.value());
        await actor.playAttackLunge(
          target?.position.clone() ?? actor.position,
          isHeavy: isHeavyAttack,
          onImpact: () {
            final impactTarget = _actors[damages.first.targetId];
            if (impactTarget != null) {
              _effect(CombatAttackEffect.slash(
                impactTarget.centerAnchor,
                elementColor: Color(move.element.colorHex),
                animSpeed: _animSpeed,
                isHeavy: isHeavyAttack,
              ));
              if (isHeavyAttack) {
                _effect(CombatAttackEffect.heavyImpact(
                  impactTarget.centerAnchor,
                  elementColor: Color(move.element.colorHex),
                  animSpeed: _animSpeed,
                ));
              }
            }
            final usesFireImpact = move.element == ElementType.fire &&
                (actor.monsterId == 'pyroclaw' ||
                    actor.monsterId == 'cinderdart');
            if (usesFireImpact) {
              unawaited(audioService?.playFireImpact() ?? Future<void>.value());
            } else {
              unawaited(audioService?.playCombatImpact(
                heavy: isHeavyAttack,
              ) ?? Future<void>.value());
            }
            final firstDamage = damages.first;
            final firstIsKo = group.whereType<UnitKO>().any(
              (ko) => ko.unitId == firstDamage.targetId,
            );
            if (!firstIsKo) {
              unawaited(audioService?.playMonsterHurt() ?? Future<void>.value());
            }
            for (final d in damages) {
              _spawnDamage(
                d,
                move.element,
                isHeavyAttack: isHeavyAttack,
                sourceFacingSign: actor.facingSign,
                willBeKnockedOut: group.whereType<UnitKO>().any(
                  (ko) => ko.unitId == d.targetId,
                ),
              );
            }
          },
        );
      } else {
        _safePlaySfx(SfxId.aoeWhoosh);
        // AOE uses the monster's family attack cue as well as the shared cast.
        unawaited(audioService?.playMonsterAttack(
          actor.monsterId,
          heavy: isHeavyAttack,
        ) ?? Future<void>.value());
        unawaited(audioService?.playMonsterVoice(
          actor.monsterId,
          heavy: isHeavyAttack,
          aoe: true,
        ) ?? Future<void>.value());
        final chargeEffect = CombatAttackEffect.aoeCharge(
          actor.centerAnchor,
          elementColor: Color(move.element.colorHex),
          animSpeed: _animSpeed,
          isSpecial: isSpecialAttack,
        );
        _effect(chargeEffect);
        await actor.playAoeCast(
          glowColor: Color(move.element.colorHex),
          onImpact: () {
            chargeEffect.release();
            final targetAnchors = damages
                .map((damage) => _actors[damage.targetId]?.centerAnchor)
                .whereType<Vector2>()
                .toList();
            if (targetAnchors.isNotEmpty) {
              final impactCenter = Vector2.zero();
              for (final anchor in targetAnchors) {
                impactCenter.add(anchor);
              }
              impactCenter.scale(1 / targetAnchors.length);
              _effect(CombatAttackEffect.aoeImpact(
                impactCenter,
                elementColor: Color(move.element.colorHex),
                animSpeed: _animSpeed,
                targetCount: targetAnchors.length,
                isHeavy: isHeavyAttack,
                isSpecial: isSpecialAttack,
              ));
            }
            final usesFireImpact = move.element == ElementType.fire &&
                (actor.monsterId == 'pyroclaw' ||
                    actor.monsterId == 'cinderdart');
            if (usesFireImpact) {
              unawaited(audioService?.playFireImpact() ?? Future<void>.value());
            } else {
              unawaited(audioService?.playCombatImpact(
                heavy: isHeavyAttack,
              ) ?? Future<void>.value());
            }
            for (final d in damages) {
              if (!_valid(generation)) {
                break;
              }
              _spawnDamage(
                d,
                move.element,
                isHeavyAttack: isHeavyAttack,
                sourceFacingSign: actor.facingSign,
                willBeKnockedOut: group.whereType<UnitKO>().any(
                  (ko) => ko.unitId == d.targetId,
                ),
              );
            }
          },
        );
      }
      onVisualStateDirty?.call(move.actorId);
    } else if (actor != null) {
      for (final e in group) {
        if (e is HealApplied) {
          _popup(e.targetId, '+${e.amount}', DamagePopupStyle.heal);
        }
        if (e is StaminaRestored) {
          _popup(e.targetId, '+${e.amount} STAM', DamagePopupStyle.stamina);
        }
        if (e is StatusApplied) {
          if (!e.blockedByImmunity) {
            final statusSound = switch (e.status) {
              StatusType.burn => SfxId.statusBurn,
              StatusType.stun => SfxId.statusStun,
              StatusType.shield => SfxId.statusShield,
              StatusType.empower => SfxId.statusEmpower,
            };
            _safePlaySfx(statusSound);
          }
          final style = switch (e.status) {
            StatusType.burn => DamagePopupStyle.burn,
            StatusType.stun => DamagePopupStyle.stun,
            StatusType.shield => DamagePopupStyle.shield,
            StatusType.empower => DamagePopupStyle.immune,
          };
          _spawnStatus(
            e.targetId,
            e.status,
            e.blockedByImmunity ? 'IMMUNE!' : e.status.name.toUpperCase(),
            style,
          );
        }
      }
      await actor.playCast(glowColor: Color(move.element.colorHex));
    }
    for (final ko in group.whereType<UnitKO>()) {
      await _playKo(ko.unitId, generation);
    }
    if (_valid(generation)) {
      await _pause(120, generation);
      onSkillBannerChanged?.call(null, null, null);
    }
  }

  static const Set<String> _aoeAttackMoveIds = {
    'cinder_wave',
    'riptide_sweep',
    'bramble_barrage',
    'radiant_gust',
    'dread_mist',
    'flare_volley',
    'cataclysm_wave',
    'caldera_rupture',
    'abyssal_tempest',
    'verdant_cataclysm',
    'solar_supernova',
    'eclipse_devour',
    'dragonflare_nova',
    'eternal_ruin',
  };

  static const Set<String> _specialAttackMoveIds = {
    'caldera_rupture',
    'abyssal_tempest',
    'verdant_cataclysm',
    'solar_supernova',
    'eclipse_devour',
    'dragonflare_nova',
    'eternal_ruin',
  };

  static const Set<String> _heavyAttackMoveIds = {
    'magma_rend',
    'ironwood_slam',
    'solar_lance',
    'eclipse_fang',
    'inferno_pike',
    'sovereign_claw',
    'monarch_edict',
    'caldera_rupture',
    'abyssal_tempest',
    'verdant_cataclysm',
    'solar_supernova',
    'eclipse_devour',
    'dragonflare_nova',
    'eternal_ruin',
  };

  void _spawnDamage(
    DamageDealt d,
    ElementType element, {
    bool isHeavyAttack = false,
    double? sourceFacingSign,
    bool willBeKnockedOut = false,
  }) {
    final actor = _actors[d.targetId];
    if (actor == null) {
      return;
    }
    _effect(
      VfxBurst.element(
        element,
        actor.centerAnchor,
        animSpeed: _animSpeed,
        isHeavy: d.isWeak || isHeavyAttack,
      ),
    );
    final style = d.absorbed > 0 && d.hpDamage == 0
        ? DamagePopupStyle.absorbed
        : d.isWeak
        ? DamagePopupStyle.weak
        : d.isResist
        ? DamagePopupStyle.resist
        : DamagePopupStyle.normal;
    final text = switch (style) {
      DamagePopupStyle.absorbed => 'BLOCKED -${d.absorbed}',
      DamagePopupStyle.weak => 'WEAK! -${d.hpDamage}',
      DamagePopupStyle.resist => 'RESIST -${d.hpDamage}',
      _ => '-${d.hpDamage}',
    };
    _popup(d.targetId, text, style);
    if (!willBeKnockedOut) {
      unawaited(actor.playHurt(
        isHeavy: d.isWeak || isHeavyAttack,
        sourceFacingSign: sourceFacingSign,
      ));
    }
    if (d.isWeak || d.rawDamage >= 120 || isHeavyAttack) {
      triggerScreenShake(
        intensity: isHeavyAttack ? 8 : 6,
        duration: isHeavyAttack ? .22 : .16,
      );
    }
    onVisualStateDirty?.call(d.targetId);
  }

  void _spawnStatus(
    String id,
    StatusType status,
    String text,
    DamagePopupStyle style,
  ) {
    final a = _actors[id];
    if (a == null) {
      return;
    }
    _effect(VfxBurst.status(status, a.centerAnchor, animSpeed: _animSpeed));
    _popup(id, text, style);
  }

  void _popup(String id, String text, DamagePopupStyle style) {
    final a = _actors[id];
    if (a != null) {
      _effect(
        DamagePopup(
          text: text,
          style: style,
          position: a.centerAnchor,
          animSpeed: _animSpeed,
        ),
      );
    }
  }

  void _effect(PositionComponent effect) {
    if (worldContainer.isMounted) {
      worldContainer.add(effect);
    }
  }

  Future<void> _playKo(String id, int generation) async {
    final actor = _actors[id];
    if (actor == null) {
      return;
    }
    unawaited(audioService?.duckMusic() ?? Future<void>.value());
    unawaited(audioService?.playMonsterDefeat() ?? Future<void>.value());
    _effect(VfxBurst.ko(actor.centerAnchor, animSpeed: _animSpeed));
    await actor.playKo();
    if (!_valid(generation)) {
      return;
    }
    _publishAnchors();
    onVisualStateDirty?.call(id);
  }

  @override
  void onRemove() {
    abortPlayback();
    _shakeTimer?.cancel();
    _disposeNotifiers();
    super.onRemove();
  }

  @override
  void dispose() {
    abortPlayback();
    _shakeTimer?.cancel();
    _disposeNotifiers();
  }

  void _disposeNotifiers() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    unitAnchorsNotifier.dispose();
    isAnimatingNotifier.dispose();
  }
}
