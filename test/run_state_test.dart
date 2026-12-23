import 'dart:io';

import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GameData gameData;

  setUpAll(() {
    gameData = GameData.fromJsonStrings(
      elements: File('assets/data/elements.json').readAsStringSync(),
      moves: File('assets/data/moves.json').readAsStringSync(),
      monsters: File('assets/data/monsters.json').readAsStringSync(),
      items: File('assets/data/items.json').readAsStringSync(),
      ladder: File('assets/data/ladder.json').readAsStringSync(),
    );
  });

  test('healing consumable restores and revives every squad member', () {
    final run = RunState()
      ..p1TeamIds.addAll(['pyroclaw', 'tideguard'])
      ..monsterCurrentHp['pyroclaw'] = 0
      ..monsterCurrentHp['tideguard'] = 100;

    run.applyConsumable(gameData.getItem('heal_tonic'), gameData);

    expect(run.monsterCurrentHp['pyroclaw'], 150);
    expect(run.monsterCurrentHp['tideguard'], 310);
  });

  test('war banner fully heals the squad and applies its attack bonus', () {
    final run = RunState()
      ..p1TeamIds.addAll(['pyroclaw', 'tideguard'])
      ..monsterCurrentHp['pyroclaw'] = 80
      ..monsterCurrentHp['tideguard'] = 100;

    run.applyConsumable(gameData.getItem('war_banner'), gameData);

    expect(run.monsterCurrentHp['pyroclaw'], 300);
    expect(run.monsterCurrentHp['tideguard'], 420);
    expect(run.permAtkBonus, 0.1);
  });

  test('applying a rune as a consumable is rejected', () {
    final run = RunState();

    expect(
      () => run.applyConsumable(gameData.getItem('strength_rune'), gameData),
      throwsArgumentError,
    );
  });

  test('runes are unique and non-runes are rejected', () {
    final run = RunState();
    final strength = gameData.getItem('strength_rune');

    run.applyRune(strength);
    run.applyRune(strength);

    expect(run.activeRunes, hasLength(1));
    expect(
      () => run.applyRune(gameData.getItem('heal_tonic')),
      throwsArgumentError,
    );
  });

  test('boss unlock requires all three Sanctum Keys', () {
    final run = RunState()..ownedKeyIds.addAll(['ember_key', 'tide_key']);

    expect(run.unlockBossIfReady(), isFalse);
    expect(run.stageIndex, 0);

    run.ownedKeyIds.add('dawn_key');
    expect(run.unlockBossIfReady(), isTrue);
    expect(run.stageIndex, 3);
  });

  test('new ladder run resets every run-scoped value', () {
    final run = RunState()
      ..mode = RunMode.localPvp
      ..p1Gold = 120
      ..p2Gold = 240
      ..p1TeamIds.add('pyroclaw')
      ..p2TeamIds.add('tideguard')
      ..rivalDraftedIds.add('briarhide')
      ..ownedKeyIds.add('ember_key')
      ..missedKeyIds.add('tide_key')
      ..activeRunes.add(gameData.getItem('strength_rune'))
      ..stageIndex = 2
      ..clearedStages.addAll([0, 1])
      ..monsterCurrentHp['pyroclaw'] = 50
      ..permAtkBonus = 0.1
      ..lastAuctionLog.add('Won lot');

    run.resetForNewRun();

    expect(run.mode, RunMode.ladder);
    expect(run.p1Gold, 1000);
    expect(run.p2Gold, 1000);
    expect(run.p1TeamIds, isEmpty);
    expect(run.p2TeamIds, isEmpty);
    expect(run.rivalDraftedIds, isEmpty);
    expect(run.ownedKeyIds, isEmpty);
    expect(run.missedKeyIds, isEmpty);
    expect(run.activeRunes, isEmpty);
    expect(run.stageIndex, 0);
    expect(run.clearedStages, isEmpty);
    expect(run.monsterCurrentHp, isEmpty);
    expect(run.permAtkBonus, 0);
    expect(run.lastAuctionLog, isEmpty);
  });

}
