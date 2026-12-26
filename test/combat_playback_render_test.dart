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
    game.stepEngine(stepTime: 0.016);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('BattleEngine MoveUsed reaches the mounted Flame sprite',
      (tester) async {
    final data = loadTestGameData();
    await Future.wait([
      'monsters/pyroclaw.png',
      'monsters/tideguard.png',
    ].map(Flame.images.load));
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
    await tester.pumpWidget(GameWidget(game: game));
    var actorsMounted = false;
    for (var frame = 0; frame < 300 && !actorsMounted; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      actorsMounted = game.isLoaded &&
          ['attacker', 'target'].every((id) {
            final unitActor = game.actorForTesting(id);
            return unitActor != null &&
                unitActor.isMounted &&
                unitActor.hasLoadedMonsterSprite &&
                unitActor.spriteComponentForTesting?.isMounted == true;
          });
    }
    expect(
      actorsMounted,
      isTrue,
      reason: 'gameLoaded=${game.isLoaded}; actors='
          ${['attacker', 'target'].map((id) {
            final a = game.actorForTesting(id);
            return '$id(loaded:${a?.isLoaded}, mounted:${a?.isMounted}, '
                'image:${a?.hasLoadedMonsterSprite}, '
                'sprite:${a?.spriteComponentForTesting?.isMounted}, '
                'error:${a?.spriteLoadErrorForTesting})';
          }).join(', ')},
    );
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
    await Future.wait([
      'monsters/cinderdart.png',
      'monsters/tideguard.png',
      'monsters/briarhide.png',
    ].map(Flame.images.load));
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
    await tester.pumpWidget(GameWidget(game: game));
    var actorsMounted = false;
    for (var frame = 0; frame < 300 && !actorsMounted; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      actorsMounted = game.isLoaded &&
          ['caster', 'victim_a', 'victim_b'].every((id) {
            final unitActor = game.actorForTesting(id);
            return unitActor != null &&
                unitActor.isMounted &&
                unitActor.hasLoadedMonsterSprite &&
                unitActor.spriteComponentForTesting?.isMounted == true;
          });
    }
    expect(
      actorsMounted,
      isTrue,
      reason: 'gameLoaded=${game.isLoaded}; actors='
          ${['caster', 'victim_a', 'victim_b'].map((id) {
            final a = game.actorForTesting(id);
            return '$id(loaded:${a?.isLoaded}, mounted:${a?.isMounted}, '
                'image:${a?.hasLoadedMonsterSprite}, '
                'sprite:${a?.spriteComponentForTesting?.isMounted}, '
                'error:${a?.spriteLoadErrorForTesting})';
          }).join(', ')},
    );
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
    await Future.wait([
      'monsters/luxwing.png',
      'monsters/tideguard.png',
    ].map(Flame.images.load));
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
    await tester.pumpWidget(GameWidget(game: game));
    var actorsMounted = false;
    for (var frame = 0; frame < 300 && !actorsMounted; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      actorsMounted = game.isLoaded &&
          ['caster', 'victim'].every((id) {
            final unitActor = game.actorForTesting(id);
            return unitActor != null &&
                unitActor.isMounted &&
                unitActor.hasLoadedMonsterSprite &&
                unitActor.spriteComponentForTesting?.isMounted == true;
          });
    }
    expect(
      actorsMounted,
      isTrue,
      reason: 'gameLoaded=${game.isLoaded}; actors='
          ${['caster', 'victim'].map((id) {
            final a = game.actorForTesting(id);
            return '$id(loaded:${a?.isLoaded}, mounted:${a?.isMounted}, '
                'image:${a?.hasLoadedMonsterSprite}, '
                'sprite:${a?.spriteComponentForTesting?.isMounted}, '
                'error:${a?.spriteLoadErrorForTesting})';
          }).join(', ')},
    );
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
