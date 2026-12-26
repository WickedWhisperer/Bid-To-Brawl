import 'dart:math';

import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/game/bid_to_brawl_game.dart';
import 'package:bid_to_brawl/game/components/combat_attack_effect.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_data.dart';

Future<void> _mountBattleGame(
  WidgetTester tester,
  BidToBrawlGame game,
  List<String> actorIds,
) async {
  game.onGameResize(Vector2(800, 800));
  await tester.runAsync(() async {
    // These are the public startup operations used internally by GameWidget
    // in Flame 1.38.2. Starting directly avoids the widget test ticker.
    // ignore: invalid_use_of_internal_member
    await game.load();
    // ignore: invalid_use_of_internal_member
    game.mount();
    await game.ready();
  });
  game.update(0);

  expect(game.isLoaded, isTrue);
  expect(game.isMounted, isTrue);
  for (final id in actorIds) {
    final actor = game.actorForTesting(id)!;
    expect(actor.isLoaded, isTrue);
    expect(actor.isMounted, isTrue);
    expect(actor.hasLoadedMonsterSprite, isTrue);
    expect(actor.spriteComponentForTesting, isNotNull);
    expect(actor.spriteComponentForTesting!.isMounted, isTrue);
    expect(actor.spriteComponentForTesting!.sprite!.image.width, 512);
  }
  game.pauseEngine();
}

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
    await _mountBattleGame(tester, game, const ['attacker', 'target']);

    final actor = game.actorForTesting('attacker')!;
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
    game.dispose();
  });

  testWidgets('status-only AoE mounts one ZIP projectile per target',
      (tester) async {
    final data = loadTestGameData();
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
    await _mountBattleGame(
      tester,
      game,
      const ['caster', 'victim_a', 'victim_b'],
    );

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
    game.dispose();
  });

  testWidgets('status-only event groups still run single-target lunge',
      (tester) async {
    final data = loadTestGameData();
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
    await _mountBattleGame(tester, game, const ['caster', 'victim']);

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
    game.dispose();
  });
}
