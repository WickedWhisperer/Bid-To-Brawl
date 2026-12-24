import 'dart:math';

import 'package:bid_to_brawl/battle/ai_controller.dart';
import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/damage_calc.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_data.dart';

late GameData data;
void main() {
  setUpAll(() => data = loadTestGameData());

  test('every monster has a zero-stamina special move', () {
    for (final monster in data.monstersById.values) {
      final special = data.getSpecialMoveForMonster(monster);
      expect(special.staminaCost, 0);
      expect(special.cooldown, 0);
    }
  });

  test('regular specials are rare while the boss proc chance is higher', () {
    BattleEngine engineFor(String monsterId, double roll) {
      final monster = data.monstersById[monsterId]!;
      final opponent = data.monstersById[monsterId == 'dreadmonarch'
          ? 'pyroclaw'
          : 'dreadmonarch']!;
      return BattleEngine(
        gameData: data,
        units: [
          BattleUnit(
            instanceId: 'actor',
            monsterDef: monster,
            team: monster.isBoss ? 1 : 0,
            slotIndex: 0,
            spd: 200,
          ),
          BattleUnit(
            instanceId: 'opponent',
            monsterDef: opponent,
            team: monster.isBoss ? 0 : 1,
            slotIndex: 0,
            spd: 1,
          ),
        ],
        random: _FixedRandom(roll),
      );
    }

    final regularNoProc = engineFor('pyroclaw', .05)..startBattle();
    expect(regularNoProc.currentUnit!.monsterDef.id, 'pyroclaw');
    expect(regularNoProc.currentUnit!.specialReady, isFalse);

    final regularProc = engineFor('pyroclaw', .02)..startBattle();
    expect(regularProc.currentUnit!.specialReady, isTrue);

    final bossProc = engineFor('dreadmonarch', .05)..startBattle();
    expect(bossProc.currentUnit!.monsterDef.id, 'dreadmonarch');
    expect(bossProc.currentUnit!.specialReady, isTrue);
  });

  test('AI chooses a special when one becomes available', () {
    final engine = BattleEngine(
      gameData: data,
      units: [
        BattleUnit(
          instanceId: 'boss',
          monsterDef: data.monstersById['dreadmonarch']!,
          team: 1,
          slotIndex: 0,
          spd: 200,
        ),
        BattleUnit(
          instanceId: 'player',
          monsterDef: data.monstersById['pyroclaw']!,
          team: 0,
          slotIndex: 0,
          spd: 1,
        ),
      ],
      random: _FixedRandom(.05),
    );
    engine.startBattle();

    final action = AIController(random: Random(1)).chooseAction(engine);
    expect(action.skillIndex, BattleEngine.specialSkillIndex);
  });

  test('special attack costs no stamina and expires after its turn', () {
    final engine = BattleEngine(
      gameData: data,
      units: [
        BattleUnit(
          instanceId: 'boss',
          monsterDef: data.monstersById['dreadmonarch']!,
          team: 1,
          slotIndex: 0,
          spd: 200,
        ),
        BattleUnit(
          instanceId: 'player',
          monsterDef: data.monstersById['pyroclaw']!,
          team: 0,
          slotIndex: 0,
          spd: 1,
        ),
      ],
      random: _FixedRandom(.05),
    );
    engine.startBattle();
    final boss = engine.currentUnit!;
    final stamina = boss.stamina;
    expect(boss.specialReady, isTrue);
    final targets = engine.getValidTargets(BattleEngine.specialSkillIndex).first;
    final events = engine.submitAction(
      BattleAction.skill(BattleEngine.specialSkillIndex, targets),
    );
    expect(events.whereType<MoveUsed>().single.moveId, 'eternal_ruin');
    expect(boss.stamina, stamina);
    expect(boss.specialReady, isFalse);
  });

  test('unused special availability expires when a normal move is chosen', () {
    final engine = BattleEngine(
      gameData: data,
      units: [
        BattleUnit(
          instanceId: 'boss',
          monsterDef: data.monstersById['dreadmonarch']!,
          team: 1,
          slotIndex: 0,
          spd: 200,
        ),
        BattleUnit(
          instanceId: 'player',
          monsterDef: data.monstersById['pyroclaw']!,
          team: 0,
          slotIndex: 0,
          spd: 1,
        ),
      ],
      random: _FixedRandom(.05),
    );
    engine.startBattle();
    final boss = engine.currentUnit!;
    expect(boss.specialReady, isTrue);

    engine.submitAction(BattleAction.skill(0, engine.getValidTargets(0).first));
    expect(boss.specialReady, isFalse);
  });

  test('element chart and damage floor', () {
    expect(
      data.getElementMultiplier(ElementType.fire, ElementType.nature),
      1.5,
    );
    expect(data.getElementMultiplier(ElementType.fire, ElementType.water), .5);
    expect(data.getElementMultiplier(ElementType.light, ElementType.dark), 1.5);
    expect(data.getElementMultiplier(ElementType.dark, ElementType.light), 1.5);
    expect(
      data.getElementMultiplier(ElementType.nature, ElementType.nature),
      1,
    );
    expect(
      DamageCalc.calculateDamage(
        atk: 1,
        powerMult: .01,
        elemMult: 1,
        attackerEmpowered: false,
        varianceOverride: 1,
      ),
      1,
    );
  });

  test('runes apply to ladder team and persisted all-zero HP is restored', () {
    final runes = [
      'strength_rune',
      'life_rune',
      'speed_rune',
      'aegis_rune',
    ].map(data.getItem).toList();
    final e = BattleEngine.forLadderStage(
      gameData: data,
      stage: data.getStage(0),
      p1TeamIds: ['pyroclaw', 'tideguard', 'briarhide'],
      rivalDraftedIds: [],
      activeRunes: runes,
      permAtkBonus: .1,
      initialP1HpById: {'pyroclaw': 0, 'tideguard': 0, 'briarhide': 0},
      random: Random(1),
    );
    for (final u in e.team0Units) {
      expect(u.hp, u.maxHp);
      expect(u.spd, u.monsterDef.spd + 15);
      expect(u.shield, lessThanOrEqualTo(DamageCalc.maxShieldFor(u.maxHp)));
      expect(u.atk, greaterThan(u.monsterDef.atk));
    }
  });

  test('one or two fallen monsters remain at zero HP between stages', () {
    final engine = BattleEngine.forLadderStage(
      gameData: data,
      stage: data.getStage(1),
      p1TeamIds: ['pyroclaw', 'tideguard', 'briarhide'],
      rivalDraftedIds: [],
      initialP1HpById: {'pyroclaw': 0, 'tideguard': 0},
      random: Random(11),
    );

    expect(engine.team0Units.map((unit) => unit.hp), [0, 0, 360]);
    expect(engine.team0Units.map((unit) => unit.isAlive), [false, false, true]);
  });

  test('final boss has upgraded stats and remains stun immune', () {
    final engine = BattleEngine.forLadderStage(
      gameData: data,
      stage: data.getStage(3),
      p1TeamIds: ['pyroclaw', 'tideguard', 'briarhide'],
      rivalDraftedIds: [],
      random: Random(12),
    );
    final boss = engine.team1Units.singleWhere((unit) => unit.isBoss);

    expect(boss.maxHp, greaterThan(760));
    expect(boss.atk, greaterThan(118));
    expect(boss.spd, 88);
    expect(boss.permanentStunImmune, isTrue);
  });

  test('stage 3 rival draft and stage 4 minions', () {
    final s3 = data.getStage(2);
    final drafted = BattleEngine.forLadderStage(
      gameData: data,
      stage: s3,
      p1TeamIds: ['pyroclaw'],
      rivalDraftedIds: ['tideguard', 'tideguard'],
      random: Random(1),
    );
    expect(drafted.team1Units.map((u) => u.monsterDef.id), [
      'tideguard',
      'tideguard',
    ]);
    expect(drafted.team1Units.map((u) => u.instanceId).toSet().length, 2);
    final s4 = data.getStage(3);
    final boss = BattleEngine.forLadderStage(
      gameData: data,
      stage: s4,
      p1TeamIds: ['pyroclaw'],
      rivalDraftedIds: [],
      random: Random(1),
    );
    final minions = boss.team1Units
        .where((u) => !u.isBoss)
        .where((u) => u.monsterDef.id == 'vexshade');
    for (final u in minions) {
      expect(u.maxHp, 180);
      expect(u.scale, .72);
      expect(u.tintHex, '#6A1B9A');
      expect(u.atk, (u.monsterDef.atk * .65).round());
    }
    expect(
      boss.team1Units.singleWhere((u) => u.isBoss).permanentStunImmune,
      true,
    );
  });

  test('charge is available when no skill is affordable', () {
    final e = BattleEngine.forLocalPvp(
      gameData: data,
      p1TeamIds: ['pyroclaw'],
      p2TeamIds: ['tideguard'],
      random: Random(1),
    );
    e.startBattle();
    final actor = e.currentUnit!;
    actor.stamina = 0;
    actor.specialReady = false;
    final action = AIController(random: Random(1)).chooseAction(e);
    expect(action.isRecharge, true);
    final events = e.submitAction(action);
    expect(actor.stamina, 50);
    expect(events.whereType<UnitRecharged>().length, 1);
  });

  test('Strength Rune is applied exactly once in a ladder battle', () {
    final state = RunState();
    final strength = data.getItem('strength_rune');
    state.applyRune(strength);

    final engine = BattleEngine.forLadderStage(
      gameData: data,
      stage: data.getStage(0),
      p1TeamIds: ['pyroclaw'],
      rivalDraftedIds: [],
      activeRunes: state.activeRunes,
      permAtkBonus: state.permAtkBonus,
      random: Random(7),
    );

    final unit = engine.team0Units.single;
    expect(state.permAtkBonus, 0);
    expect(unit.atk, (unit.monsterDef.atk * 1.18).round());
  });

  test('AOE AI choice is independent of enemy list order', () {
    BattleEngine makeEngine(bool reverseEnemies) {
      final actor = BattleUnit(
        instanceId: 'pyroclaw',
        monsterDef: data.monstersById['pyroclaw']!,
        team: 0,
        slotIndex: 0,
        spd: 200,
      );
      final tideguard = BattleUnit(
        instanceId: 'tideguard',
        monsterDef: data.monstersById['tideguard']!,
        team: 1,
        slotIndex: 0,
        spd: 10,
      );
      final briarhide = BattleUnit(
        instanceId: 'briarhide',
        monsterDef: data.monstersById['briarhide']!,
        team: 1,
        slotIndex: 1,
        spd: 9,
      );
      return BattleEngine(
        gameData: data,
        units: [
          actor,
          if (reverseEnemies) briarhide else tideguard,
          if (reverseEnemies) tideguard else briarhide,
        ],
        random: Random(17),
      )..startBattle();
    }

    final first = AIController(random: Random(23)).chooseAction(
      makeEngine(false),
    );
    final reversed = AIController(random: Random(23)).chooseAction(
      makeEngine(true),
    );

    expect(reversed.skillIndex, first.skillIndex);
    expect(reversed.targetIds.toSet(), first.targetIds.toSet());
  });

  test('single-target moves reject multiple otherwise valid targets', () {
    final actor = BattleUnit(
      instanceId: 'pyroclaw',
      monsterDef: data.monstersById['pyroclaw']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
    );
    final first = BattleUnit(
      instanceId: 'tideguard',
      monsterDef: data.monstersById['tideguard']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
    );
    final second = BattleUnit(
      instanceId: 'briarhide',
      monsterDef: data.monstersById['briarhide']!,
      team: 1,
      slotIndex: 1,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, first, second],
      random: Random(2),
    )..startBattle();

    expect(
      () => engine.submitAction(
        BattleAction.skill(0, [first.instanceId, second.instanceId]),
      ),
      throwsArgumentError,
    );
    expect(actor.stamina, actor.maxStamina);
    expect(first.hp, first.maxHp);
    expect(second.hp, second.maxHp);
    expect(engine.currentUnit, same(actor));
    expect(engine.turnsTaken, 0);
  });

  test('area moves require every living target exactly once', () {
    final actor = BattleUnit(
      instanceId: 'pyroclaw',
      monsterDef: data.monstersById['pyroclaw']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
    );
    final first = BattleUnit(
      instanceId: 'tideguard',
      monsterDef: data.monstersById['tideguard']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
    );
    final second = BattleUnit(
      instanceId: 'briarhide',
      monsterDef: data.monstersById['briarhide']!,
      team: 1,
      slotIndex: 1,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, first, second],
      random: Random(5),
    )..startBattle();

    expect(
      () => engine.submitAction(BattleAction.skill(1, [first.instanceId])),
      throwsArgumentError,
    );
    expect(
      () => engine.submitAction(
        BattleAction.skill(
          1,
          [first.instanceId, second.instanceId, second.instanceId],
        ),
      ),
      throwsArgumentError,
    );
    expect(actor.stamina, actor.maxStamina);
    expect(engine.turnsTaken, 0);

    final events = engine.submitAction(
      BattleAction.skill(1, [second.instanceId, first.instanceId]),
    );
    expect(
      events.whereType<MoveUsed>().single.targetIds,
      [first.instanceId, second.instanceId],
    );
  });

  test('battle setup rejects missing teams and duplicate unit IDs', () {
    final player = BattleUnit(
      instanceId: 'shared',
      monsterDef: data.monstersById['pyroclaw']!,
      team: 0,
      slotIndex: 0,
    );
    final opponent = BattleUnit(
      instanceId: 'shared',
      monsterDef: data.monstersById['tideguard']!,
      team: 1,
      slotIndex: 0,
    );

    expect(
      () => BattleEngine(gameData: data, units: [player]),
      throwsArgumentError,
    );
    expect(
      () => BattleEngine(gameData: data, units: [player, opponent]),
      throwsArgumentError,
    );
  });

  test('local PvP applies each rune using its item definition value', () {
    final runes = [
      'strength_rune',
      'life_rune',
      'speed_rune',
      'aegis_rune',
    ].map(data.getItem).toList();
    final engine = BattleEngine.forLocalPvp(
      gameData: data,
      p1TeamIds: ['pyroclaw'],
      p2TeamIds: ['pyroclaw'],
      p1Runes: runes,
      random: Random(4),
    );
    final player = engine.team0Units.single;
    final opponent = engine.team1Units.single;

    expect(player.atk, (player.monsterDef.atk * 1.18).round());
    expect(player.maxHp, (player.monsterDef.hp * 1.22).round());
    expect(player.spd, player.monsterDef.spd + 15);
    expect(player.shield, DamageCalc.calcShieldAmount(player.maxHp, .2));
    expect(player.shieldTurns, 3);
    expect(opponent.atk, opponent.monsterDef.atk);
    expect(opponent.maxHp, opponent.monsterDef.hp);
    expect(opponent.spd, opponent.monsterDef.spd);
    expect(opponent.shield, 0);
  });

  test('burn status ticks on the target turn and decrements its duration', () {
    final actor = BattleUnit(
      instanceId: 'pyroclaw',
      monsterDef: data.monstersById['pyroclaw']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
    );
    final target = BattleUnit(
      instanceId: 'tideguard',
      monsterDef: data.monstersById['tideguard']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, target],
      random: _FixedRandom(0),
    )..startBattle();

    expect(engine.currentUnit, same(actor));
    final events = engine.submitAction(
      BattleAction.skill(1, engine.getValidTargets(1).first),
    );

    expect(events.whereType<StatusApplied>().any(
      (event) => event.status == StatusType.burn && !event.blockedByImmunity,
    ), isTrue);
    expect(events.whereType<BurnTicked>(), hasLength(1));
    expect(target.burnTurns, 1);
    final moveDamage = events
        .whereType<DamageDealt>()
        .where((event) => event.targetId == target.instanceId)
        .fold<int>(0, (total, event) => total + event.hpDamage);
    final burnDamage = events
        .whereType<BurnTicked>()
        .fold<int>(0, (total, event) => total + event.damage);
    expect(target.hp, target.maxHp - moveDamage - burnDamage);
  });

  test('stun skips a turn and grants temporary stun immunity', () {
    final actor = BattleUnit(
      instanceId: 'luxwing',
      monsterDef: data.monstersById['luxwing']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
    );
    final target = BattleUnit(
      instanceId: 'tideguard',
      monsterDef: data.monstersById['tideguard']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
      stunTurns: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, target],
      random: _FixedRandom(0),
    )..startBattle();

    final events = engine.submitAction(
      BattleAction.skill(0, engine.getValidTargets(0).first),
    );

    expect(events.whereType<UnitStunned>().map((event) => event.unitId),
        contains('tideguard'));
    expect(target.stunTurns, 0);
    expect(target.stunImmuneTurns, 1);
    expect(engine.currentUnit, same(actor));
  });

  test('boss stun immunity rejects an applied stun status', () {
    final actor = BattleUnit(
      instanceId: 'luxwing',
      monsterDef: data.monstersById['luxwing']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
    );
    final boss = BattleUnit(
      instanceId: 'dreadmonarch',
      monsterDef: data.monstersById['dreadmonarch']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, boss],
      random: _FixedRandom(0),
    )..startBattle();

    final events = engine.submitAction(
      BattleAction.skill(2, engine.getValidTargets(2).first),
    );

    final rejected = events.whereType<StatusApplied>().singleWhere(
      (event) => event.status == StatusType.stun,
    );
    expect(rejected.blockedByImmunity, isTrue);
    expect(boss.stunTurns, 0);
  });

  test('AOE resolves every living enemy even when an earlier target is KOed', () {
    final actor = BattleUnit(
      instanceId: 'pyroclaw',
      monsterDef: data.monstersById['pyroclaw']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
    );
    final first = BattleUnit(
      instanceId: 'tideguard',
      monsterDef: data.monstersById['tideguard']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
      hp: 1,
    );
    final second = BattleUnit(
      instanceId: 'briarhide',
      monsterDef: data.monstersById['briarhide']!,
      team: 1,
      slotIndex: 1,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, first, second],
      random: _FixedRandom(0),
    )..startBattle();

    final events = engine.submitAction(
      BattleAction.skill(1, engine.getValidTargets(1).first),
    );

    expect(events.whereType<UnitKO>().map((event) => event.unitId),
        contains('tideguard'));
    expect(events.whereType<DamageDealt>().map((event) => event.targetId),
        containsAll(['tideguard', 'briarhide']));
    expect(second.hp, lessThan(second.maxHp));
    expect(first.hp, 0);
  });

  test('team shield application respects the per-unit shield cap', () {
    final actor = BattleUnit(
      instanceId: 'tideguard',
      monsterDef: data.monstersById['tideguard']!,
      team: 0,
      slotIndex: 0,
      spd: 200,
      shield: 200,
    );
    final ally = BattleUnit(
      instanceId: 'pyroclaw',
      monsterDef: data.monstersById['pyroclaw']!,
      team: 0,
      slotIndex: 1,
      spd: 1,
      shield: 149,
    );
    final opponent = BattleUnit(
      instanceId: 'dreadmonarch',
      monsterDef: data.monstersById['dreadmonarch']!,
      team: 1,
      slotIndex: 0,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [actor, ally, opponent],
      random: _FixedRandom(0),
    )..startBattle();

    engine.submitAction(
      BattleAction.skill(2, engine.getValidTargets(2).first),
    );

    expect(actor.shield, DamageCalc.maxShieldFor(actor.maxHp));
    expect(ally.shield, DamageCalc.maxShieldFor(ally.maxHp));
  });

}

class _FixedRandom implements Random {
  const _FixedRandom(this.value);

  final double value;

  @override
  bool nextBool() => value < 0.5;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => 0;
}
