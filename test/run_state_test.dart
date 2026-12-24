import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_data.dart';

void main() {
  late GameData gameData;

  setUpAll(() => gameData = loadTestGameData());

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

  test('draft and auction settlements notify once per transition', () {
    final run = RunState();
    var notifications = 0;
    run.addListener(() => notifications++);

    run.completeMonsterDraft(
      playerMonsterIds: ['pyroclaw', 'tideguard', 'briarhide'],
      rivalMonsterIds: ['luxwing', 'vexshade', 'cinderdart'],
      playerGold: 620,
      rivalGold: 580,
      isLocalPvp: false,
      auctionLog: ['Draft complete'],
    );
    expect(notifications, 1);
    expect(run.p1TeamIds, ['pyroclaw', 'tideguard', 'briarhide']);
    expect(run.rivalDraftedIds, ['luxwing', 'vexshade', 'cinderdart']);
    expect(run.p1Gold, 620);

    run.settleIntermission(
      playerGold: 400,
      wonKeyIds: ['ember_key'],
      missedKeyIds: ['tide_key'],
      wonRuneIds: ['strength_rune'],
      wonConsumableIds: ['heal_tonic'],
      gameData: gameData,
      auctionLog: ['Won Ember Key'],
    );
    expect(notifications, 2);
    expect(run.ownedKeyIds, contains('ember_key'));
    expect(run.missedKeyIds, contains('tide_key'));
    expect(run.activeRunes.single.id, 'strength_rune');
    expect(run.lastAuctionLog, ['Won Ember Key']);

    run.settleKeyReauction(
      playerGold: 350,
      wonKeyIds: ['tide_key'],
      missedKeyIds: const [],
      auctionLog: ['Recovered Tide Key'],
    );
    expect(notifications, 3);
    expect(run.ownedKeyIds, containsAll(['ember_key', 'tide_key']));
    expect(run.missedKeyIds, isEmpty);
    run.dispose();
  });

  test('consumable effect, not the item ID, determines its behaviour', () {
    final run = RunState()
      ..p1TeamIds.addAll(['pyroclaw', 'tideguard'])
      ..monsterCurrentHp['pyroclaw'] = 80
      ..monsterCurrentHp['tideguard'] = 100;
    final customBanner = ItemDef(
      id: 'custom_banner',
      name: 'Custom Banner',
      kind: ItemKind.consumable,
      description: 'Test item',
      startBid: 10,
      aiMaxCap: 20,
      statTag: 'FULL HP +12% ATK',
      value: 0.12,
      iconPath: '',
      effect: ConsumableEffect.fullHealAndAttackBoost,
    );

    run.applyConsumable(customBanner, gameData);

    expect(run.monsterCurrentHp['pyroclaw'], 300);
    expect(run.monsterCurrentHp['tideguard'], 420);
    expect(run.permAtkBonus, 0.12);
    run.dispose();
  });

  test('battle results persist HP, rewards and stage progression together', () {
    final run = RunState()
      ..stageIndex = 0
      ..ownedKeyIds.addAll(RunState.requiredKeyIds);

    var notifications = 0;
    run.addListener(() => notifications++);
    run.recordBattleResult(
      currentHpByMonsterId: {'pyroclaw': 120, 'tideguard': 200},
      goldEarned: 350,
      clearedStageIndex: 1,
    );

    expect(run.monsterCurrentHp, {'pyroclaw': 120, 'tideguard': 200});
    expect(run.p1Gold, 1350);
    expect(run.clearedStages, contains(1));
    expect(run.stageIndex, 2);
    expect(notifications, 1);

    run.recordBattleResult(
      currentHpByMonsterId: {'pyroclaw': 90},
      clearedStageIndex: 3,
      isBossStage: true,
    );
    expect(run.stageIndex, 3);
    expect(run.clearedStages, contains(3));
    expect(run.monsterCurrentHp['pyroclaw'], 90);
    run.dispose();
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
