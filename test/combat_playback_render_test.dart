import 'dart:math';

import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/game/bid_to_brawl_game.dart';
import 'package:bid_to_brawl/game/components/combat_attack_effect.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_data.dart';

Future<void> _pumpFrames(
  WidgetTester tester,
  BidToBrawlGame game,
  int frames,
) async {
  for (var i = 0; i < frames; i++) {
    game.update(0.016);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('BattleEngine MoveUsed reaches the mounted Flame sprite',
      (tester) async {
    final data = loadTestGameData();
    print('PLAYBACK_TEST_1: preload images');
    await Future.wait([
      'monsters/pyroclaw.png',
      'monsters/tideguard.png',
    ].map((asset) =>
        Flame.images.load(asset).timeout(const Duration(seconds: 8))));
    print('PLAYBACK_TEST_1: images ready');
    final attackerDef = data.monstersById['pyroclaw']!;
    final targetDef = data.monstersById['tideguard']!;
    final moves = data.getMovesForMonster(attackerDef);
    final moveIndex = moves.indexWhere(
      (move) =>
          move.targetType == TargetType.singleEnemy &&
          move.powerMult < 1.3 &&
          move.staminaCost <= 100,
    );
    expect(moveIndex, greaterThanOrEqualTo(0));

    final attacker = BattleUnit(
      instanceId: 'attacker',
      monsterDef: attackerDef,
      team: 0,
      slotIndex: 0,
      spd: 1000,
    );
    final target = BattleUnit(
      instanceId: 'target',
      monsterDef: targetDef,
      team: 1,
      slotIndex: 0,
      maxHp: 10000,
      hp: 10000,
      spd: 1,
    );
    final engine = BattleEngine(
      gameData: data,
      units: [attacker, target],
      random: Random(7),
    );
    engine.startBattle();
    expect(engine.currentUnit?.instanceId, 'attacker');
    final events = engine.submitAction(
      BattleAction.skill(moveIndex, const ['target']),
    );
    expect(events.whereType<MoveUsed>().length, 1);

    final game = BidToBrawlGame(
      backgroundId: 'dawn_meadow',
      initialUnits: [attacker, target],
      moveDefinitions: data.movesById,
    );
    print('PLAYBACK_TEST: before widget');
    await tester
        .pumpWidget(GameWidget(game: game))
        .timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: widget attached');
    await Future<void>.sync(game.toBeLoaded)
        .timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: game loaded');
    await tester.pump();
    print('PLAYBACK_TEST: mount pump, gameMounted=${game.isMounted}');
    await game.ready().timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: game ready');
    await tester.pump();
    expect(game.actorForTesting('attacker')!.isLoaded, isTrue);
    expect(game.actorForTesting('attacker')!.isMounted, isTrue);
    expect(game.actorForTesting('attacker')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('attacker')!.spriteComponentForTesting!.isMounted, isTrue);
    expect(game.actorForTesting('target')!.isLoaded, isTrue);
    expect(game.actorForTesting('target')!.isMounted, isTrue);
    expect(game.actorForTesting('target')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('target')!.spriteComponentForTesting!.isMounted, isTrue);
    game.pauseEngine();

    final actor = game.actorForTesting('attacker')!;
    expect(actor.isMounted, isTrue);
    expect(actor.hasLoadedMonsterSprite, isTrue);
    final homeX = actor.position.x;
    final sprite = actor.spriteComponentForTesting!;
    final spriteHomeX = sprite.absolutePosition.x;

    final playback = game.playEvents(events);
    await _pumpFrames(tester, game, 7);
    expect(actor.combatAnimationName, 'lunge');
    expect(actor.position.x, lessThan(homeX - 8));
    expect(sprite.absolutePosition.x, lessThan(spriteHomeX - 8));

    await _pumpFrames(tester, game, 90);
    await playback;
    expect(actor.combatAnimationName, 'none');
    expect(actor.position.x, closeTo(homeX, 0.001));
    expect(game.isAnimatingNotifier.value, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });


  testWidgets('status-only AoE mounts one ZIP projectile per target',
      (tester) async {
    final data = loadTestGameData();
    print('PLAYBACK_TEST_2: preload images');
    await Future.wait([
      'monsters/cinderdart.png',
      'monsters/tideguard.png',
      'monsters/briarhide.png',
    ].map((asset) =>
        Flame.images.load(asset).timeout(const Duration(seconds: 8))));
    print('PLAYBACK_TEST_2: images ready');
    final attackerDef = data.monstersById['cinderdart']!;
    final targetADef = data.monstersById['tideguard']!;
    final targetBDef = data.monstersById['briarhide']!;
    final move = data.movesById['flare_volley']!;
    final units = [
      BattleUnit(
        instanceId: 'caster',
        monsterDef: attackerDef,
        team: 0,
        slotIndex: 0,
      ),
      BattleUnit(
        instanceId: 'victim_a',
        monsterDef: targetADef,
        team: 1,
        slotIndex: 0,
      ),
      BattleUnit(
        instanceId: 'victim_b',
        monsterDef: targetBDef,
        team: 1,
        slotIndex: 1,
      ),
    ];
    final game = BidToBrawlGame(
      backgroundId: 'dawn_meadow',
      initialUnits: units,
      moveDefinitions: data.movesById,
    );
    print('PLAYBACK_TEST: before widget');
    await tester
        .pumpWidget(GameWidget(game: game))
        .timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: widget attached');
    await Future<void>.sync(game.toBeLoaded)
        .timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: game loaded');
    await tester.pump();
    print('PLAYBACK_TEST: mount pump, gameMounted=${game.isMounted}');
    await game.ready().timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: game ready');
    await tester.pump();
    expect(game.actorForTesting('caster')!.isLoaded, isTrue);
    expect(game.actorForTesting('caster')!.isMounted, isTrue);
    expect(game.actorForTesting('caster')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('caster')!.spriteComponentForTesting!.isMounted, isTrue);
    expect(game.actorForTesting('victim_a')!.isLoaded, isTrue);
    expect(game.actorForTesting('victim_a')!.isMounted, isTrue);
    expect(game.actorForTesting('victim_a')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('victim_a')!.spriteComponentForTesting!.isMounted, isTrue);
    expect(game.actorForTesting('victim_b')!.isLoaded, isTrue);
    expect(game.actorForTesting('victim_b')!.isMounted, isTrue);
    expect(game.actorForTesting('victim_b')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('victim_b')!.spriteComponentForTesting!.isMounted, isTrue);
    game.pauseEngine();

    final caster = game.actorForTesting('caster')!;
    final events = <BattleEvent>[
      MoveUsed(
        'caster',
        move.id,
        move.name,
        move.element,
        const ['victim_a', 'victim_b'],
      ),
      for (final id in ['victim_a', 'victim_b'])
        StatusApplied(
          'caster',
          id,
          StatusType.burn,
          move.statusDuration,
          0,
          false,
        ),
    ];
    final playback = game.playEvents(events);

    // The 18th frame crosses release; the 19th mounts queued projectiles.
    await _pumpFrames(tester, game, 19);
    expect(caster.combatAnimationName, 'aoeCast');
    expect(
      game.worldContainer.children
          .whereType<CombatProjectileEffect>()
          .length,
      2,
    );

    // Cross the .50 impact beat; all status-only selected targets must react.
    await _pumpFrames(tester, game, 18);
    expect(game.actorForTesting('victim_a')!.combatAnimationName, 'hurt');
    expect(game.actorForTesting('victim_b')!.combatAnimationName, 'hurt');

    await _pumpFrames(tester, game, 47);
    await playback;
    expect(caster.combatAnimationName, 'none');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('status-only event groups still run single-target lunge',
      (tester) async {
    final data = loadTestGameData();
    print('PLAYBACK_TEST_3: preload images');
    await Future.wait([
      'monsters/luxwing.png',
      'monsters/tideguard.png',
    ].map((asset) =>
        Flame.images.load(asset).timeout(const Duration(seconds: 8))));
    print('PLAYBACK_TEST_3: images ready');
    final attackerDef = data.monstersById['luxwing']!;
    final targetDef = data.monstersById['tideguard']!;
    final move = data.movesById['blinding_flare']!;
    final units = [
      BattleUnit(
        instanceId: 'caster',
        monsterDef: attackerDef,
        team: 0,
        slotIndex: 0,
      ),
      BattleUnit(
        instanceId: 'victim',
        monsterDef: targetDef,
        team: 1,
        slotIndex: 0,
      ),
    ];
    final game = BidToBrawlGame(
      backgroundId: 'dawn_meadow',
      initialUnits: units,
      moveDefinitions: data.movesById,
    );
    print('PLAYBACK_TEST: before widget');
    await tester
        .pumpWidget(GameWidget(game: game))
        .timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: widget attached');
    await Future<void>.sync(game.toBeLoaded)
        .timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: game loaded');
    await tester.pump();
    print('PLAYBACK_TEST: mount pump, gameMounted=${game.isMounted}');
    await game.ready().timeout(const Duration(seconds: 8));
    print('PLAYBACK_TEST: game ready');
    await tester.pump();
    expect(game.actorForTesting('caster')!.isLoaded, isTrue);
    expect(game.actorForTesting('caster')!.isMounted, isTrue);
    expect(game.actorForTesting('caster')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('caster')!.spriteComponentForTesting!.isMounted, isTrue);
    expect(game.actorForTesting('victim')!.isLoaded, isTrue);
    expect(game.actorForTesting('victim')!.isMounted, isTrue);
    expect(game.actorForTesting('victim')!.hasLoadedMonsterSprite, isTrue);
    expect(game.actorForTesting('victim')!.spriteComponentForTesting!.isMounted, isTrue);
    game.pauseEngine();

    final actor = game.actorForTesting('caster')!;
    final homeX = actor.position.x;
    final events = <BattleEvent>[
      MoveUsed(
        'caster',
        move.id,
        move.name,
        move.element,
        const ['victim'],
      ),
      StatusApplied(
        'caster',
        'victim',
        StatusType.stun,
        move.statusDuration,
        0,
        false,
      ),
    ];
    final playback = game.playEvents(events);
    await _pumpFrames(tester, game, 7);
    expect(actor.combatAnimationName, 'lunge');
    expect(actor.position.x, lessThan(homeX - 8));

    await _pumpFrames(tester, game, 90);
    await playback;
    expect(actor.combatAnimationName, 'none');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
