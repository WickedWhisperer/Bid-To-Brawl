import 'dart:convert';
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
    expect(run.monsterCurrentHp['tideguard'], 250);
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
}
