import 'dart:math';

import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/battle/damage_calc.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/models/stage_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';

/// Deterministic-friendly, pure combat rules. UI code consumes emitted events.
final class BattleEngine {
  BattleEngine({
    required this.gameData,
    required List<BattleUnit> units,
    Random? random,
  }) : _units = List.of(units),
       random = random ?? Random() {
    _validateUnits();
  }

  void _validateUnits() {
    if (_units.isEmpty) {
      throw ArgumentError('A battle requires units on both teams.');
    }
    final ids = <String>{};
    final livingTeams = <int>{};
    for (final unit in _units) {
      if (unit.team != 0 && unit.team != 1) {
        throw ArgumentError.value(
          unit.team,
          'unit.team',
          'Expected team 0 or 1',
        );
      }
      if (unit.instanceId.isEmpty || !ids.add(unit.instanceId)) {
        throw ArgumentError('Battle unit IDs must be non-empty and unique.');
      }
      if (unit.isAlive) {
        livingTeams.add(unit.team);
      }
    }
    if (!livingTeams.contains(0) || !livingTeams.contains(1)) {
      throw ArgumentError(
        'A battle requires at least one living unit per team.',
      );
    }
  }

  final GameData gameData;
  final Random random;
  final List<BattleUnit> _units;
  final List<BattleUnit> _queue = [];
  int _queueIndex = 0;
  BattleUnit? _current;
  int _roundNumber = 0;
  int turnsTaken = 0;
  int totalPlayerDamage = 0;
  int? winnerTeam;
  bool _started = false;
  bool get isFinished => winnerTeam != null;
  List<BattleUnit> get units => List.unmodifiable(_units);
  List<BattleUnit> get team0Units =>
      List.unmodifiable(_units.where((u) => u.team == 0));
  List<BattleUnit> get team1Units =>
      List.unmodifiable(_units.where((u) => u.team == 1));
  int get roundNumber => _roundNumber;
  BattleUnit? get currentUnit => _current;
  BattleUnit? unitById(String id) {
    for (final unit in _units) {
      if (unit.instanceId == id) {
        return unit;
      }
    }
    return null;
  }

  factory BattleEngine.forLadderStage({
    required GameData gameData,
    required StageDef stage,
    required List<String> p1TeamIds,
    required List<String> rivalDraftedIds,
    List<ItemDef> activeRunes = const [],
    double permAtkBonus = 0,
    Map<String, int>? initialP1HpById,
    Random? random,
  }) {
    final runesById = <String, ItemDef>{
      for (final rune in activeRunes)
        if (rune.kind == ItemKind.rune) rune.id: rune,
    };
    double runeValue(String id) => runesById[id]?.value ?? 0;
    final atkBonus = permAtkBonus + runeValue('strength_rune');
    final hpBonus = runeValue('life_rune');
    final spdBonus = runeValue('speed_rune').round();
    final squadWiped = p1TeamIds.every(
      (id) => (initialP1HpById?[id] ?? 1) <= 0,
    );
    final units = <BattleUnit>[];
    for (var i = 0; i < p1TeamIds.length; i++) {
      final def = gameData.monstersById[p1TeamIds[i]]!;
      final maxHp = (def.hp * (1 + hpBonus)).round();
      final saved = initialP1HpById?[def.id] ?? maxHp;
      // A monster knocked out earlier returns with 25% HP. If the whole squad
      // fell (retry or bounty), everyone is fully restored instead.
      final hp = saved > 0
          ? min(saved, maxHp)
          : squadWiped
          ? maxHp
          : maxHp ~/ 4;
      final unit = BattleUnit(
        instanceId: 'p_${i + 1}_${def.id}',
        monsterDef: def,
        team: 0,
        slotIndex: i,
        maxHp: maxHp,
        hp: hp,
        atk: (def.atk * (1 + atkBonus)).round(),
        spd: def.spd + spdBonus,
      );
      if (runesById.containsKey('aegis_rune')) {
        unit.shield = min(
          DamageCalc.maxShieldFor(maxHp),
          DamageCalc.calcShieldAmount(maxHp, runeValue('aegis_rune')),
        );
        unit.shieldTurns = 3;
      }
      units.add(unit);
    }
    final ids = stage.usesRivalDraft && rivalDraftedIds.isNotEmpty
        ? rivalDraftedIds
        : stage.enemyMonsterIds;
    final counts = <String, int>{};
    for (var i = 0; i < ids.length; i++) {
      final def = gameData.monstersById[ids[i]]!;
      final seq = (counts[def.id] ?? 0) + 1;
      counts[def.id] = seq;
      final boss = def.isBoss;
      final minion = stage.isBossStage && !boss;
      final scaledHp = minion
          ? (stage.minionHpOverride ?? (def.hp * stage.enemyHpScale).round())
          : (def.hp * stage.enemyHpScale).round();
      final atkScale = minion
          ? (stage.minionAtkScale ?? stage.enemyAtkScale)
          : stage.enemyAtkScale;
      units.add(
        BattleUnit(
          instanceId: 'e_${seq}_${def.id}',
          monsterDef: def,
          team: 1,
          slotIndex: i,
          maxHp: scaledHp,
          atk: (def.atk * (boss ? stage.enemyAtkScale : atkScale)).round(),
          permanentStunImmune: boss || def.permanentStunImmune,
          isBoss: boss,
          scale: minion ? (stage.minionScale ?? 1) : 1,
          tintHex: minion
              ? (stage.minionTintHex ?? stage.enemyTintHex)
              : stage.enemyTintHex,
        ),
      );
    }
    return BattleEngine(gameData: gameData, units: units, random: random);
  }

  factory BattleEngine.forLocalPvp({
    required GameData gameData,
    required List<String> p1TeamIds,
    required List<String> p2TeamIds,
    List<ItemDef> p1Runes = const [],
    List<ItemDef> p2Runes = const [],
    Random? random,
  }) {
    Map<String, ItemDef> runeDefinitions(List<ItemDef> runes) => {
      for (final rune in runes)
        if (rune.kind == ItemKind.rune) rune.id: rune,
    };

    final p1RunesById = runeDefinitions(p1Runes);
    final p2RunesById = runeDefinitions(p2Runes);

    List<BattleUnit> team(
      List<String> ids,
      int teamIndex,
      Map<String, ItemDef> runesById,
    ) {
      double runeValue(String id) => runesById[id]?.value ?? 0;
      return [
        for (var i = 0; i < ids.length; i++)
          BattleUnit(
            instanceId: 't${teamIndex}_${i + 1}_${ids[i]}',
            monsterDef: gameData.monstersById[ids[i]]!,
            team: teamIndex,
            slotIndex: i,
            maxHp:
                (gameData.monstersById[ids[i]]!.hp *
                        (1 + runeValue('life_rune')))
                    .round(),
            atk:
                (gameData.monstersById[ids[i]]!.atk *
                        (1 + runeValue('strength_rune')))
                    .round(),
            spd:
                gameData.monstersById[ids[i]]!.spd +
                runeValue('speed_rune').round(),
          ),
      ];
    }

    final units = [
      ...team(p1TeamIds, 0, p1RunesById),
      ...team(p2TeamIds, 1, p2RunesById),
    ];
    for (final unit in units) {
      final runesById = unit.team == 0 ? p1RunesById : p2RunesById;
      final aegisValue = runesById['aegis_rune']?.value ?? 0;
      if (aegisValue > 0) {
        unit.shield = min(
          DamageCalc.maxShieldFor(unit.maxHp),
          DamageCalc.calcShieldAmount(unit.maxHp, aegisValue),
        );
        unit.shieldTurns = 3;
      }
    }
    return BattleEngine(gameData: gameData, units: units, random: random);
  }

  static const int specialSkillIndex = 4;
  static const int turnStaminaRegen = 8;
  static const int restStamina = 30;

  MoveDef? getSkillMove(int skillIndex) {
    final actor = _current;
    if (actor == null || skillIndex < 0) {
      return null;
    }
    final moves = gameData.getMovesForMonster(actor.monsterDef);
    if (skillIndex < moves.length) {
      return moves[skillIndex];
    }
    if (skillIndex == specialSkillIndex) {
      return gameData.getSpecialMoveForMonster(actor.monsterDef);
    }
    return null;
  }

  bool isSkillUsable(int skillIndex) {
    final actor = _current;
    if (actor == null || !actor.isAlive) {
      return false;
    }
    final move = getSkillMove(skillIndex);
    if (move == null) {
      return false;
    }
    if (skillIndex == specialSkillIndex) {
      return actor.specialReady;
    }
    return actor.stamina >= move.staminaCost &&
        (actor.cooldowns[move.id] ?? 0) == 0;
  }

  List<List<String>> getValidTargets(int skillIndex) {
    if (_current == null) {
      return const [];
    }
    final move = getSkillMove(skillIndex);
    if (move == null) {
      return const [];
    }
    final actor = _current!;
    final pool = _units.where((u) => u.isAlive).toList();
    switch (move.targetType) {
      case TargetType.singleEnemy:
        return [
          for (final u in pool.where((u) => u.team != actor.team))
            [u.instanceId],
        ];
      case TargetType.allEnemies:
        return [
          [
            for (final u in pool.where((u) => u.team != actor.team))
              u.instanceId,
          ],
        ];
      case TargetType.self:
        return [
          [actor.instanceId],
        ];
      case TargetType.singleAlly:
        return [
          for (final u in pool.where((u) => u.team == actor.team))
            [u.instanceId],
        ];
      case TargetType.allAllies:
        return [
          [
            for (final u in pool.where((u) => u.team == actor.team))
              u.instanceId,
          ],
        ];
    }
  }

  List<BattleUnit> previewNextTurns([int count = 6]) {
    if (count <= 0 || isFinished) {
      return const [];
    }
    if (!_units.any((unit) => unit.isAlive)) {
      return const [];
    }
    final result = <BattleUnit>[];
    result.addAll(_queue.skip(_queueIndex).where((u) => u.isAlive));
    while (result.length < count) {
      result.addAll(_sortedLiving());
    }
    return result.take(count).toList();
  }

  List<BattleUnit> _sortedLiving() {
    final living = _units.where((u) => u.isAlive).toList();
    living.shuffle(random);
    living.sort((a, b) => b.spd.compareTo(a.spd));
    return living;
  }

  List<BattleEvent> startBattle() {
    if (_started) {
      throw StateError('Battle already started');
    }
    _started = true;
    return _advance(startRound: true);
  }

  List<BattleEvent> submitAction(BattleAction action) {
    if (!_started || _current == null || isFinished) {
      throw StateError('No action is currently expected');
    }
    final actor = _current!;
    final events = <BattleEvent>[];
    if (action.isRecharge) {
      turnsTaken++;
      final old = actor.stamina;
      actor.stamina = min(actor.maxStamina, old + restStamina);
      events.add(
        UnitRecharged(actor.instanceId, actor.stamina - old, actor.stamina),
      );
    } else {
      final idx = action.skillIndex;
      if (idx == null || !isSkillUsable(idx)) {
        throw ArgumentError('Skill cannot be used');
      }
      final move = getSkillMove(idx);
      if (move == null) {
        throw ArgumentError('Unknown skill');
      }
      final ids = _resolveActionTargets(idx, move, action.targetIds);
      turnsTaken++;
      if (idx == specialSkillIndex) {
        actor.charge = 0;
      } else {
        actor.stamina = max(0, actor.stamina - move.staminaCost);
        actor.charge = min(
          BattleUnit.maxCharge,
          actor.charge + BattleUnit.chargePerMove,
        );
      }
      if (move.cooldown > 0) {
        actor.cooldowns[move.id] = move.cooldown;
      }
      events.add(MoveUsed(actor.instanceId, move, List.unmodifiable(ids)));
      for (final id in ids) {
        final target = unitById(id);
        if (target == null || !target.isAlive) {
          continue;
        }
        _applyMoveToTarget(
          actor: actor,
          target: target,
          move: move,
          events: events,
        );
      }
    }
    _tickBuffs(actor, events);
    if (actor.stunImmuneTurns > 0) {
      actor.stunImmuneTurns--;
    }
    _current = null;
    _checkEnd(events);
    if (!isFinished) {
      events.addAll(_advance());
    }
    return events;
  }

  /// Counts down buffs at the end of a turn. A buff the unit has just given
  /// itself is skipped, so it lasts for its full number of later turns.
  void _tickBuffs(BattleUnit unit, List<BattleEvent> events) {
    bool isNew(StatusType status) => events.whereType<StatusApplied>().any(
      (e) => e.targetId == unit.instanceId && e.status == status,
    );
    if (unit.empowerTurns > 0 && !isNew(StatusType.empower)) {
      unit.empowerTurns--;
    }
    if (unit.shieldTurns > 0 &&
        !isNew(StatusType.shield) &&
        --unit.shieldTurns == 0) {
      unit.shield = 0;
    }
  }

  List<String> _resolveActionTargets(
    int skillIndex,
    MoveDef move,
    List<String> requestedIds,
  ) {
    final groups = getValidTargets(skillIndex);
    final validIds = groups.expand((group) => group).toSet();
    final requestedSet = requestedIds.toSet();
    if (requestedIds.isEmpty ||
        requestedSet.length != requestedIds.length ||
        requestedIds.any((id) => !validIds.contains(id))) {
      throw ArgumentError('Invalid or duplicate target');
    }

    switch (move.targetType) {
      case TargetType.singleEnemy:
      case TargetType.singleAlly:
      case TargetType.self:
        if (requestedIds.length != 1) {
          throw ArgumentError(
            'Single-target moves require exactly one valid target',
          );
        }
        return requestedIds;
      case TargetType.allEnemies:
      case TargetType.allAllies:
        final expectedIds = groups.single;
        if (requestedIds.length != expectedIds.length ||
            !requestedSet.containsAll(expectedIds)) {
          throw ArgumentError(
            'Area moves require every valid target exactly once',
          );
        }
        return expectedIds;
    }
  }

  void _applyMoveToTarget({
    required BattleUnit actor,
    required BattleUnit target,
    required MoveDef move,
    required List<BattleEvent> events,
  }) {
    if (move.powerMult > 0) {
      _applyDamage(actor, target, move, events);
      if (!target.isAlive) {
        return;
      }
    }

    if (move.healPercent > 0) {
      final amount = min(
        target.maxHp - target.hp,
        DamageCalc.calcHealAmount(target.maxHp, move.healPercent),
      );
      target.hp += amount;
      events.add(
        HealApplied(actor.instanceId, target.instanceId, amount, target.hp),
      );
    }
    if (move.staminaRestore > 0) {
      final old = target.stamina;
      target.stamina = min(target.maxStamina, old + move.staminaRestore);
      events.add(
        StaminaRestored(
          actor.instanceId,
          target.instanceId,
          target.stamina - old,
          target.stamina,
        ),
      );
    }
    if (move.shieldPercent > 0 || move.statusType == StatusType.shield) {
      final old = target.shield;
      target.shield = min(
        DamageCalc.maxShieldFor(target.maxHp),
        old + DamageCalc.calcShieldAmount(target.maxHp, move.shieldPercent),
      );
      target.shieldTurns = max(
        target.shieldTurns,
        move.statusDuration > 0 ? move.statusDuration : 3,
      );
      events.add(
        StatusApplied(
          actor.instanceId,
          target.instanceId,
          StatusType.shield,
          target.shieldTurns,
          target.shield - old,
          false,
        ),
      );
    }
    _applyStatus(actor, target, move, events);
  }

  void _applyDamage(
    BattleUnit actor,
    BattleUnit target,
    MoveDef move,
    List<BattleEvent> events,
  ) {
    final multiplier = gameData.getElementMultiplier(
      move.element,
      target.monsterDef.element,
    );
    final rawDamage = DamageCalc.calculateDamage(
      atk: actor.atk,
      powerMult: move.powerMult,
      elemMult: multiplier,
      attackerEmpowered: actor.empowerTurns > 0,
      random: random,
    );
    final absorption = DamageCalc.applyShieldAbsorption(
      incomingDamage: rawDamage,
      currentShield: target.shield,
    );
    target.shield = absorption.remainingShield;
    if (target.shield == 0) {
      target.shieldTurns = 0;
    }
    target.hp -= absorption.hpDamage;
    if (actor.team == 0) {
      totalPlayerDamage += min(
        target.hp + absorption.hpDamage,
        absorption.hpDamage,
      );
    }
    events.add(
      DamageDealt(
        actor.instanceId,
        target.instanceId,
        rawDamage,
        absorption.absorbed,
        absorption.hpDamage,
        target.hp,
        target.shield,
        multiplier,
        isWeak: DamageCalc.isWeak(multiplier),
        isResist: DamageCalc.isResist(multiplier),
      ),
    );
    if (target.hp <= 0) {
      target.hp = 0;
      events.add(UnitKO(target.instanceId, target.team));
    }
  }

  void _applyStatus(
    BattleUnit actor,
    BattleUnit target,
    MoveDef move,
    List<BattleEvent> events,
  ) {
    final status = move.statusType;
    if (status == null ||
        status == StatusType.shield ||
        random.nextDouble() >= move.statusChance) {
      return;
    }
    if (status == StatusType.stun && target.isStunImmune) {
      events.add(
        StatusApplied(
          actor.instanceId,
          target.instanceId,
          status,
          move.statusDuration,
          0,
          true,
        ),
      );
      return;
    }
    switch (status) {
      case StatusType.stun:
        target.stunTurns = max(target.stunTurns, move.statusDuration);
      case StatusType.burn:
        target.burnTurns = max(target.burnTurns, move.statusDuration);
      case StatusType.empower:
        target.empowerTurns = max(target.empowerTurns, move.statusDuration);
      case StatusType.shield:
        break;
    }
    events.add(
      StatusApplied(
        actor.instanceId,
        target.instanceId,
        status,
        move.statusDuration,
        0,
        false,
      ),
    );
  }

  List<BattleEvent> _advance({bool startRound = false}) {
    final events = <BattleEvent>[];
    if (startRound || _queueIndex >= _queue.length) {
      _roundNumber++;
      _queue
        ..clear()
        ..addAll(_sortedLiving());
      _queueIndex = 0;
      events.add(
        RoundStarted(
          _roundNumber,
          List.unmodifiable(_queue.map((u) => u.instanceId)),
        ),
      );
    }
    while (_queueIndex < _queue.length && !isFinished) {
      final u = _queue[_queueIndex++];
      if (!u.isAlive) {
        continue;
      }
      _current = u;
      u.tickCooldowns();
      if (u.burnTurns > 0) {
        final d = DamageCalc.calcBurnDamage(u.maxHp);
        u.hp -= d;
        u.burnTurns--;
        events.add(BurnTicked(u.instanceId, d, u.hp, u.burnTurns));
        if (u.hp <= 0) {
          u.hp = 0;
          events.add(UnitKO(u.instanceId, u.team));
          _current = null;
          _checkEnd(events);
          if (isFinished) {
            break;
          }
          continue;
        }
      }
      u.stamina = min(u.maxStamina, u.stamina + turnStaminaRegen);
      if (u.stunTurns > 0) {
        _tickBuffs(u, const []);
        u.stunTurns--;
        if (u.stunTurns == 0 && !u.permanentStunImmune) {
          u.stunImmuneTurns = 1;
        }
        events.add(
          UnitStunned(
            u.instanceId,
            stunImmuneGranted: !u.permanentStunImmune,
          ),
        );
        _current = null;
        _checkEnd(events);
        if (isFinished) {
          break;
        }
        continue;
      }
      events.add(
        TurnStarted(u.instanceId, u.stamina, Map.unmodifiable(u.cooldowns)),
      );
      return events;
    }
    if (!isFinished) {
      events.addAll(_advance());
    }
    return events;
  }

  void _checkEnd(List<BattleEvent> events) {
    final a = team0Units.where((u) => u.isAlive).length;
    final b = team1Units.where((u) => u.isAlive).length;
    if (a == 0 || b == 0) {
      winnerTeam = a == 0 ? 1 : 0;
      _current = null;
      events.add(BattleEnded(winnerTeam!, turnsTaken, totalPlayerDamage, a));
    }
  }
}
