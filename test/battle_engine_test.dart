import 'dart:io';
import 'dart:math';

import 'package:bid_to_brawl/battle/ai_controller.dart';
import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/damage_calc.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

late GameData data;
void main() {
  setUpAll(() {
    String read(String name) =>
        File('assets/data/$name.json').readAsStringSync();
    data = GameData.fromJsonStrings(
      elements: read('elements'),
      moves: read('moves'),
      monsters: read('monsters'),
      items: read('items'),
      ladder: read('ladder'),
    );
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

  test('local PvP has symmetric base stats and independent runes', () {
    final strength = data.getItem('strength_rune');
    final e = BattleEngine.forLocalPvp(
      gameData: data,
      p1TeamIds: ['pyroclaw'],
      p2TeamIds: ['pyroclaw'],
      p1Runes: [strength],
      random: Random(4),
    );
    expect(
      e.team0Units.single.atk,
      (e.team0Units.single.monsterDef.atk * 1.18).round(),
    );
    expect(e.team1Units.single.atk, e.team1Units.single.monsterDef.atk);
  });
}
