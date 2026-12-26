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
      audioService?.playSfx(id) ?? Future<void>.value(),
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
          _popup(
            event.unitId,
            '-${event.damage} BURN',
            DamagePopupStyle.burn,
          );
          final actor = _actors[event.unitId];
          if (actor != null) {
            async.unawaited(actor.playHit());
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
            _effect(
              CombatEffect(
                style: AttackStyle.buff,
                color: effectColor(ElementType.water),
                source: a.homeCenter,
                targets: [a.homeCenter],
                animSpeed: _animSpeed,
              ),
            );
            _popup(
              event.unitId,
              '+${event.restored} STAM',
              DamagePopupStyle.stamina,
            );
            await a.playMove(AttackStyle.buff);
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
                .where(
                  (entry) =>
                      entry.value.team == event.winnerTeam &&
                      entry.value.isAlive,
                )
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
    MoveUsed used,
    List<BattleEvent> group,
    int generation,
  ) async {
    clearHighlights();
    final move = used.move;
    final style = AttackStyle.of(move);
    final actor = _actors[used.actorId];
    final isSpecial = _units[used.actorId]?.monsterDef.specialMoveId == move.id;
    final heavy = style == AttackStyle.leap || isSpecial;
    onSkillBannerChanged?.call(
      move.name,
      move.element,
      style == AttackStyle.cast ? 'AOE' : move.element.label.toUpperCase(),
    );
    final knockouts = <Future<void>>[];
    if (actor != null) {
      final targets = used.targetIds
          .map((id) => _actors[id])
          .whereType<MonsterActor>()
          .toList();
      if (move.powerMult > 0) {
        _playAttackCues(actor, style, heavy);
      }
      _effect(
        CombatEffect(
          style: style,
          color: effectColor(move.element),
          source: actor.homeCenter,
          targets: [for (final target in targets) target.homeCenter],
          animSpeed: _animSpeed,
        ),
      );
      await actor.playMove(
        style,
        targetPosition: targets.isEmpty ? null : targets.first.homePosition,
        onImpact: () {
          if (_valid(generation)) {
            _impact(used, group, style, heavy, knockouts, generation);
          }
        },
      );
    }
    await Future.wait(knockouts);
    if (_valid(generation)) {
      await _pause(250, generation);
      onSkillBannerChanged?.call(null, null, null);
    }
  }

  void _playAttackCues(MonsterActor actor, AttackStyle style, bool heavy) {
    final aoe = style == AttackStyle.cast;
    if (aoe) {
      _safePlaySfx(SfxId.aoeWhoosh);
    }
    async.unawaited(
      audioService?.playMonsterAttack(actor.monsterId, heavy: heavy) ??
          Future<void>.value(),
    );
    async.unawaited(
      audioService?.playMonsterVoice(
            actor.monsterId,
            heavy: heavy,
            aoe: aoe,
          ) ??
          Future<void>.value(),
    );
  }

  /// Shows everything a move did, at the moment its animation connects.
  void _impact(
    MoveUsed used,
    List<BattleEvent> group,
    AttackStyle style,
    bool heavy,
    List<Future<void>> knockouts,
    int generation,
  ) {
    final damages = group.whereType<DamageDealt>().toList();
    final koIds = group.whereType<UnitKO>().map((ko) => ko.unitId).toSet();
    if (damages.isEmpty) {
      _showSupport(group);
    } else {
      final element = used.move.element;
      final actorId = _actors[used.actorId]?.monsterId;
      final usesFireImpact =
          element == ElementType.fire &&
          (actorId == 'pyroclaw' || actorId == 'cinderdart');
      async.unawaited(
        (usesFireImpact
                ? audioService?.playFireImpact()
                : audioService?.playCombatImpact(heavy: heavy)) ??
            Future<void>.value(),
      );
      if (style != AttackStyle.cast &&
          !koIds.contains(damages.first.targetId)) {
        async.unawaited(
          audioService?.playMonsterHurt() ?? Future<void>.value(),
        );
      }
      for (final damage in damages) {
        _showDamage(damage);
        if (!koIds.contains(damage.targetId)) {
          final target = _actors[damage.targetId];
          if (target != null) {
            async.unawaited(target.playHit());
          }
        }
      }
      for (final id in koIds) {
        knockouts.add(_playKo(id, generation, knockedBack: true));
      }
      if (style == AttackStyle.leap || style == AttackStyle.cast) {
        triggerScreenShake(intensity: 16, duration: .275);
      }
    }
    for (final id in {used.actorId, ...used.targetIds}) {
      onVisualStateDirty?.call(id);
    }
  }

  /// Floating text for heals, stamina and buffs.
  void _showSupport(List<BattleEvent> group) {
    for (final e in group) {
      if (e is HealApplied) {
        _popup(e.targetId, '+${e.amount}', DamagePopupStyle.heal);
      }
      if (e is StaminaRestored) {
        _popup(e.targetId, '+${e.amount} STAM', DamagePopupStyle.stamina);
      }
      if (e is StatusApplied) {
        if (!e.blockedByImmunity) {
          _safePlaySfx(switch (e.status) {
            StatusType.burn => SfxId.statusBurn,
            StatusType.stun => SfxId.statusStun,
            StatusType.shield => SfxId.statusShield,
            StatusType.empower => SfxId.statusEmpower,
          });
        }
        _popup(
          e.targetId,
          e.blockedByImmunity ? 'IMMUNE!' : e.status.name.toUpperCase(),
          switch (e.status) {
            StatusType.burn => DamagePopupStyle.burn,
            StatusType.stun => DamagePopupStyle.stun,
            StatusType.shield => DamagePopupStyle.shield,
            StatusType.empower => DamagePopupStyle.immune,
          },
        );
      }
    }
  }

  void _showDamage(DamageDealt d) {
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
        )..priority = 3000,
      );
    }
  }

  void _effect(PositionComponent effect) {
    if (worldContainer.isMounted) {
      worldContainer.add(effect);
    }
  }

  Future<void> _playKo(
    String id,
    int generation, {
    bool knockedBack = false,
  }) async {
    final actor = _actors[id];
    if (actor == null) {
      return;
    }
    async.unawaited(audioService?.duckMusic() ?? Future<void>.value());
    async.unawaited(audioService?.playMonsterDefeat() ?? Future<void>.value());
    await actor.playKo(knockedBack: knockedBack);
    if (!_valid(generation)) {
      return;
    }
    _publishAnchors();
    onVisualStateDirty?.call(id);
  }
}
