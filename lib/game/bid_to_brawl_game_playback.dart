part of 'bid_to_brawl_game.dart';

extension _BidToBrawlPlayback on BidToBrawlGame {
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
    async.unawaited(
      audioService?.playSfx(id) ??
          Future<void>.value(),
    );
  }

  Future<void> _playEvents(List<BattleEvent> events) async {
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
            async.unawaited(actor.playHurt());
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

    // The compact battle screen chooses choreography from move data, not
    // from the result events. Status-only and support moves must animate too.
    final damages = group.whereType<DamageDealt>().toList();
    final damagedIds = damages.map((event) => event.targetId).toSet();
    final moveDef = _moveDefinitions[move.moveId];
    final isHeavyAttack = moveDef != null
        ? moveDef.powerMult >= 1.3
        : _heavyAttackMoveIds.contains(move.moveId);
    final animationStyle = moveDef == null
        ? ((_aoeAttackMoveIds.contains(move.moveId) ||
                    move.targetIds.length > 1)
              ? CombatAnimationStyle.cast
              : damages.isEmpty
              ? CombatAnimationStyle.buff
              : isHeavyAttack
              ? CombatAnimationStyle.leap
              : CombatAnimationStyle.lunge)
        : classifyCombatAnimationStyle(
            targetType: moveDef.targetType,
            powerMult: moveDef.powerMult,
          );
    final isAoeAttack = animationStyle == CombatAnimationStyle.cast;
    final isBuffAttack = animationStyle == CombatAnimationStyle.buff;
    final isLeapAttack = animationStyle == CombatAnimationStyle.leap;
    final isSpecialAttack =
        _units[move.actorId]?.monsterDef.specialMoveId == move.moveId;
    final subtitle = isAoeAttack
        ? 'AOE'
        : move.element.label.toUpperCase();
    onSkillBannerChanged?.call(move.moveName, move.element, subtitle);

    final actor = _actors[move.actorId];
    final koIds = group.whereType<UnitKO>().map((event) => event.unitId).toSet();
    final koAnimations = <Future<void>>[];
    final startedKo = <String>{};
    final startedHurt = <String>{};

    void startKoAtImpact(String targetId) {
      if (_valid(generation) &&
          koIds.contains(targetId) &&
          startedKo.add(targetId)) {
        koAnimations.add(_playKo(targetId, generation));
      }
    }

    void showTargetImpact(
      String targetId, {
      required bool isBuff,
      bool showSlashMarks = false,
    }) {
      final target = _actors[targetId];
      if (target == null) {
        return;
      }
      _effect(CombatAttackEffect.targetImpact(
        target.centerAnchor,
        elementColor: Color(move.element.colorHex),
        animSpeed: _animSpeed,
        isHeavy: isHeavyAttack,
        isBuff: isBuff,
        showSlashMarks: showSlashMarks,
      ));
    }

    void applyDamageEvents() {
      for (final damage in damages) {
        if (!_valid(generation)) {
          return;
        }
        _spawnDamage(
          damage,
          move.element,
          isHeavyAttack: isHeavyAttack,
          sourceFacingSign: actor?.facingSign,
          willBeKnockedOut: koIds.contains(damage.targetId),
        );
        startedHurt.add(damage.targetId);
        startKoAtImpact(damage.targetId);
      }
    }

    void reactToTargetsWithoutDamage() {
      if (isBuffAttack) {
        return;
      }
      for (final targetId in move.targetIds) {
        if (damagedIds.contains(targetId) || koIds.contains(targetId)) {
          continue;
        }
        final target = _actors[targetId];
        if (target != null && startedHurt.add(targetId)) {
          async.unawaited(target.playHurt(
            isHeavy: isHeavyAttack,
            sourceFacingSign: actor?.facingSign,
          ));
        }
      }
    }

    void showResultPopups() {
      for (final event in group) {
        if (event is HealApplied) {
          _popup(
            event.targetId,
            '+${event.amount}',
            DamagePopupStyle.heal,
          );
        } else if (event is StaminaRestored) {
          _popup(
            event.targetId,
            '+${event.amount} STAM',
            DamagePopupStyle.stamina,
          );
        } else if (event is StatusApplied) {
          if (!event.blockedByImmunity) {
            final statusSound = switch (event.status) {
              StatusType.burn => SfxId.statusBurn,
              StatusType.stun => SfxId.statusStun,
              StatusType.shield => SfxId.statusShield,
              StatusType.empower => SfxId.statusEmpower,
            };
            _safePlaySfx(statusSound);
          }
          final style = switch (event.status) {
            StatusType.burn => DamagePopupStyle.burn,
            StatusType.stun => DamagePopupStyle.stun,
            StatusType.shield => DamagePopupStyle.shield,
            StatusType.empower => DamagePopupStyle.immune,
          };
          _spawnStatus(
            event.targetId,
            event.status,
            event.blockedByImmunity
                ? 'IMMUNE!'
                : event.status.name.toUpperCase(),
            style,
          );
        }
      }
    }

    void playImpactAudio({required bool heavy}) {
      final usesFireImpact = move.element == ElementType.fire &&
          actor != null &&
          (actor.monsterId == 'pyroclaw' || actor.monsterId == 'cinderdart');
      if (usesFireImpact) {
        async.unawaited(
          audioService?.playFireImpact() ?? Future<void>.value(),
        );
      } else {
        async.unawaited(audioService?.playCombatImpact(
          heavy: heavy,
        ) ?? Future<void>.value());
      }
      if (damages.any((damage) => !koIds.contains(damage.targetId))) {
        async.unawaited(
          audioService?.playMonsterHurt() ?? Future<void>.value(),
        );
      }
    }

    if (actor != null && isBuffAttack) {
      final chargeEffect = CombatAttackEffect.aoeCharge(
        actor.centerAnchor,
        elementColor: Color(move.element.colorHex),
        animSpeed: _animSpeed,
        isSpecial: isSpecialAttack,
      );
      _effect(chargeEffect);

      await actor.playCast(
        glowColor: Color(move.element.colorHex),
        onImpact: () {
          if (!_valid(generation)) {
            return;
          }
          chargeEffect.release();
          for (final targetId in move.targetIds) {
            showTargetImpact(targetId, isBuff: true);
          }
          applyDamageEvents();
          showResultPopups();
        },
      );
    } else if (actor != null && isAoeAttack) {
      // Area moves always use the caster/projectile choreography, even when
      // the move applies only statuses and therefore emits no DamageDealt.
      _safePlaySfx(SfxId.aoeWhoosh);
      async.unawaited(audioService?.playMonsterAttack(
        actor.monsterId,
        heavy: isHeavyAttack,
      ) ?? Future<void>.value());
      async.unawaited(audioService?.playMonsterVoice(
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
        onRelease: () {
          if (!_valid(generation)) {
            return;
          }
          final source = actor.centerAnchor;
          // One projectile per selected target, not per damage event.
          for (final targetId in move.targetIds) {
            final target = _actors[targetId];
            if (target == null) {
              continue;
            }
            _effect(CombatProjectileEffect(
              source: source,
              target: target.centerAnchor,
              elementColor: Color(move.element.colorHex),
              animSpeed: _animSpeed,
              duration: actor.aoeProjectileFlightSec,
              arcHeight: 90,
            ));
          }
        },
        onImpact: () {
          if (!_valid(generation)) {
            return;
          }
          chargeEffect.release();
          for (final targetId in move.targetIds) {
            showTargetImpact(targetId, isBuff: false);
          }
          triggerScreenShake(intensity: 9, duration: .275);
          playImpactAudio(heavy: isHeavyAttack);
          applyDamageEvents();
          reactToTargetsWithoutDamage();
          showResultPopups();
        },
      );
    } else if (actor != null &&
        (animationStyle == CombatAnimationStyle.lunge ||
            animationStyle == CombatAnimationStyle.leap)) {
      // Single-target lunge/leap is selected by the move definition, not
      // by whether the result group happened to contain a damage event.
      final targetId = move.targetIds.isNotEmpty
          ? move.targetIds.first
          : damages.isNotEmpty
          ? damages.first.targetId
          : null;
      final target = targetId == null ? null : _actors[targetId];

      async.unawaited(audioService?.playMonsterAttack(
        actor.monsterId,
        heavy: isHeavyAttack,
      ) ?? Future<void>.value());
      async.unawaited(audioService?.playMonsterVoice(
        actor.monsterId,
        heavy: isHeavyAttack,
        aoe: false,
      ) ?? Future<void>.value());

      await actor.playAttackLunge(
        target?.footAnchor ?? actor.footAnchor,
        isHeavy: isLeapAttack,
        onImpact: () {
          if (!_valid(generation)) {
            return;
          }
          if (targetId != null) {
            final impactTarget = _actors[targetId];
            if (impactTarget != null) {
              _effect(CombatAttackEffect.slash(
                impactTarget.centerAnchor,
                elementColor: Color(move.element.colorHex),
                animSpeed: _animSpeed,
                isHeavy: isLeapAttack,
              ));
              showTargetImpact(
                targetId,
                isBuff: false,
                showSlashMarks: true,
              );
              if (isHeavyAttack) {
                _effect(CombatAttackEffect.heavyImpact(
                  impactTarget.centerAnchor,
                  elementColor: Color(move.element.colorHex),
                  animSpeed: _animSpeed,
                ));
              }
            }
          }

          playImpactAudio(heavy: isHeavyAttack);
          applyDamageEvents();
          reactToTargetsWithoutDamage();
          showResultPopups();
        },
      );
    } else if (actor != null) {
      // Defensive fallback for an unknown move definition. Keep the event
      // presentation, but don't silently misclassify known move types.
      await actor.playCast(glowColor: Color(move.element.colorHex));
      applyDamageEvents();
      showResultPopups();
    }

    if (actor != null) {
      onVisualStateDirty?.call(move.actorId);
    }
    if (koAnimations.isNotEmpty) {
      await Future.wait(koAnimations);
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
      async.unawaited(actor.playHurt(
        isHeavy: d.isWeak || isHeavyAttack,
        sourceFacingSign: sourceFacingSign,
      ));
    }
    if (d.isWeak || d.rawDamage >= 120 || isHeavyAttack) {
      triggerScreenShake(
        intensity: isHeavyAttack ? 9 : 6,
        duration: isHeavyAttack ? .275 : .16,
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
    async.unawaited(audioService?.duckMusic() ?? Future<void>.value());
    async.unawaited(audioService?.playMonsterDefeat() ?? Future<void>.value());
    _effect(VfxBurst.ko(actor.centerAnchor, animSpeed: _animSpeed));
    await actor.playKo();
    if (!_valid(generation)) {
      return;
    }
    _publishAnchors();
    onVisualStateDirty?.call(id);
  }
}
