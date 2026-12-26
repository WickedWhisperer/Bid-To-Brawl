import 'package:bid_to_brawl/game/components/monster_actor.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

class _ActorHarness extends FlameGame {
  _ActorHarness(this.actor);

  final MonsterActor actor;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await world.add(actor);
  }
}

MonsterActor _actor({
  double facingSign = 1,
  Vector2? position,
}) => MonsterActor(
  monsterId: 'pyroclaw',
  name: 'Pyroclaw',
  elementColor: const Color(0xfff05a24),
  facingSign: facingSign,
  actorScale: 1,
  isBoss: false,
  position: position ?? Vector2(350, 400),
);

Future<_ActorHarness> _mountActorGame(
  WidgetTester tester,
  MonsterActor actor,
) async {
  final game = _ActorHarness(actor);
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

  // Flush any final lifecycle event after all onLoad futures have completed.
  game.update(0);
  expect(game.isLoaded, isTrue);
  expect(game.isMounted, isTrue);
  expect(actor.isLoaded, isTrue);
  expect(actor.isMounted, isTrue);
  expect(actor.hasLoadedMonsterSprite, isTrue);
  expect(actor.spriteComponentForTesting, isNotNull);
  expect(actor.spriteComponentForTesting!.isMounted, isTrue);
  expect(actor.spriteComponentForTesting!.sprite!.image.width, 512);

  game.pauseEngine();
  return game;
}

Future<void> _pumpFrames(
  WidgetTester tester,
  _ActorHarness game,
  int frames,
) async {
  for (var i = 0; i < frames; i++) {
    game.update(0.016);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ZIP choreography through mounted Flame sprite hierarchy', () {
    testWidgets('wind-up and lunge move the real mounted PNG child',
        (tester) async {
      final actor = _actor();
      final game = await _mountActorGame(tester, actor);
      final home = actor.position.clone();
      final sprite = actor.spriteComponentForTesting!;
      final spriteHome = sprite.absolutePosition.clone();

      final animation = actor.playAttackLunge(Vector2(680, 400));
      await _pumpFrames(tester, game, 7); // 112ms inside the 220ms wind-up.

      expect(actor.combatAnimationName, 'lunge');
      expect(actor.position.x, lessThan(home.x - 10));
      expect(sprite.absolutePosition.x, lessThan(spriteHome.x - 10));

      await _pumpFrames(tester, game, 63);
      await animation;
      expect(actor.combatAnimationName, 'none');
      expect(actor.position.x, closeTo(home.x, 0.001));
      expect(actor.position.y, closeTo(home.y, 0.001));

      actor.removeFromParent();
      game.update(0);
    });

    testWidgets('heavy attack uses the ZIP leap arc on the child sprite',
        (tester) async {
      final actor = _actor();
      final game = await _mountActorGame(tester, actor);
      final sprite = actor.spriteComponentForTesting!;
      final spriteHomeY = sprite.absolutePosition.y;

      final animation = actor.playAttackLunge(
        Vector2(680, 400),
        isHeavy: true,
      );
      await _pumpFrames(tester, game, 28); // Near the apex of eased travel.
      expect(actor.combatAnimationName, 'leap');
      expect(sprite.absolutePosition.y, lessThan(spriteHomeY - 180));
      expect(actor.position.x, greaterThan(350));
      expect(actor.position.y, closeTo(400, 0.001));

      await _pumpFrames(tester, game, 44);
      await animation;
      expect(actor.position.x, closeTo(350, 0.001));

      actor.removeFromParent();
      game.update(0);
    });

    testWidgets('cast keeps the ZIP lift, forward jerk and impact timing',
        (tester) async {
      final actor = _actor();
      final game = await _mountActorGame(tester, actor);
      final home = actor.position.clone();
      var impacts = 0;
      final animation = actor.playCast(onImpact: () => impacts++);

      await _pumpFrames(tester, game, 27); // 432ms: rising cast, before impact.
      expect(actor.combatAnimationName, 'cast');
      expect(actor.headAnchor.y, lessThan(home.y - 20));
      expect(impacts, 0);

      await _pumpFrames(tester, game, 8); // Cross t=.50 / 550ms.
      expect(actor.position.x, closeTo(home.x + 25, 1));
      expect(impacts, 1);

      await _pumpFrames(tester, game, 35);
      await animation;
      expect(actor.position.x, closeTo(home.x, 0.001));
      expect(impacts, 1);

      actor.removeFromParent();
      game.update(0);
    });

    testWidgets('AoE projectiles release at .25 and impact at .50',
        (tester) async {
      final actor = _actor();
      final game = await _mountActorGame(tester, actor);
      var releases = 0;
      var impacts = 0;
      final animation = actor.playAoeCast(
        onRelease: () => releases++,
        onImpact: () => impacts++,
      );

      await _pumpFrames(tester, game, 18);
      expect(releases, 1);
      expect(impacts, 0);

      await _pumpFrames(tester, game, 18);
      expect(releases, 1);
      expect(impacts, 1);

      await _pumpFrames(tester, game, 35);
      await animation;
      expect(actor.combatAnimationName, 'none');
      expect(releases, 1);
      expect(impacts, 1);

      actor.removeFromParent();
      game.update(0);
    });

    testWidgets('target recoil moves away from the attack direction',
        (tester) async {
      final actor = _actor(facingSign: -1);
      final game = await _mountActorGame(tester, actor);
      final home = actor.position.clone();
      final animation = actor.playHurt(sourceFacingSign: 1);

      await _pumpFrames(tester, game, 5);
      expect(actor.position.x, greaterThan(home.x + 20));
      expect(actor.combatVisualOffset.x, greaterThan(20));

      await _pumpFrames(tester, game, 17);
      await animation;
      expect(actor.position.x, closeTo(home.x, 0.001));

      actor.removeFromParent();
      game.update(0);
    });

    testWidgets('KO fades and slides down over 700ms', (tester) async {
      final actor = _actor();
      final game = await _mountActorGame(tester, actor);
      final homeY = actor.position.y;
      final animation = actor.playKo();

      await _pumpFrames(tester, game, 22);
      expect(actor.actorOpacity, lessThan(0.6));
      expect(actor.position.y, greaterThan(homeY + 35));

      await _pumpFrames(tester, game, 23);
      await animation;
      expect(actor.actorOpacity, 0);
      expect(
        actor.position.y,
        closeTo(homeY + 0.3 * 302, 0.001),
      );

      actor.removeFromParent();
      game.update(0);
    });
  });
}
