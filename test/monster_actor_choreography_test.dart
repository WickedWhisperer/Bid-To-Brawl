import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bid_to_brawl/game/components/monster_actor.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart';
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

Future<void> _pumpFrames(
  WidgetTester tester,
  _ActorHarness game,
  int frames,
) async {
  for (var i = 0; i < frames; i++) {
    game.stepEngine(stepTime: 0.016);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<_ActorHarness> _waitForMountedSprite(
  WidgetTester tester,
  MonsterActor actor,
) async {
  await Flame.images.load('monsters/pyroclaw.png');
  final game = _ActorHarness(actor);
  await tester.pumpWidget(GameWidget(game: game));

  // Keep pumping real Flutter frames so Flame can finish onLoad/onMount for
  // the actor and its SpriteComponent child before the engine is paused.
  var mounted = false;
  for (var frame = 0; frame < 240 && !mounted; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    final sprite = actor.spriteComponentForTesting;
    mounted = actor.isMounted &&
        actor.hasLoadedMonsterSprite &&
        sprite != null &&
        sprite.isMounted;
  }

  expect(
    mounted,
    isTrue,
    reason: 'actorLoaded=${actor.isLoaded}, actorMounted=${actor.isMounted}, '
        'gameLoaded=${game.isLoaded}, spriteReady=${actor.hasLoadedMonsterSprite}, '
        'spriteMounted=${actor.spriteComponentForTesting?.isMounted}, '
        'spriteError=${actor.spriteLoadErrorForTesting}',
  );
  expect(actor.spriteComponentForTesting, isNotNull);
  expect(actor.spriteComponentForTesting!.isMounted, isTrue);
  expect(actor.hasLoadedMonsterSprite, isTrue);
  expect(actor.spriteComponentForTesting!.sprite!.image.width, 512);
  game.pauseEngine();
  return game;
}

Future<ui.Rect> _paintedBounds(MonsterActor actor) async {
  const width = 800;
  const height = 800;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..translate(40, 40);
  // Render the mounted component tree, not MonsterActor.render() in isolation.
  actor.renderTree(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final pixels = (await image.toByteData(
    format: ui.ImageByteFormat.rawRgba,
  ))!;

  var left = width;
  var top = height;
  var right = 0;
  var bottom = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final alpha = pixels.getUint8((y * width + x) * 4 + 3);
      if (alpha > 8) {
        left = math.min(left, x);
        top = math.min(top, y);
        right = math.max(right, x);
        bottom = math.max(bottom, y);
      }
    }
  }
  image.dispose();
  picture.dispose();
  return ui.Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right.toDouble(),
    bottom.toDouble(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ZIP choreography through mounted Flame sprite hierarchy', () {
    testWidgets('wind-up and lunge move the real mounted PNG pixels',
        (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1;

      final actor = _actor();
      final game = await _waitForMountedSprite(tester, actor);
      final home = actor.position.clone();
      final sprite = actor.spriteComponentForTesting!;
      final spriteHome = sprite.absolutePosition.clone();
      final before = await _paintedBounds(actor);

      final animation = actor.playAttackLunge(Vector2(680, 400));
      await _pumpFrames(tester, game, 7); // 112ms inside the 220ms wind-up.

      expect(actor.combatAnimationName, 'lunge');
      expect(actor.position.x, lessThan(home.x - 10));
      expect(sprite.absolutePosition.x, lessThan(spriteHome.x - 10));
      final duringWindUp = await _paintedBounds(actor);
      expect(duringWindUp.left, lessThan(before.left - 4));

      await _pumpFrames(tester, game, 63);
      await animation;
      expect(actor.combatAnimationName, 'none');
      expect(actor.position.x, closeTo(home.x, 0.001));
      expect(actor.position.y, closeTo(home.y, 0.001));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('heavy attack uses the ZIP leap arc on the child sprite',
        (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1;
      final actor = _actor();
      final game = await _waitForMountedSprite(tester, actor);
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
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('cast keeps the ZIP lift, forward jerk and impact timing',
        (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1;
      final actor = _actor();
      final game = await _waitForMountedSprite(tester, actor);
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
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('AoE projectiles release at .25 and impact at .50',
        (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1;
      final actor = _actor();
      final game = await _waitForMountedSprite(tester, actor);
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
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('target recoil moves away from the attack direction',
        (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1;
      final actor = _actor(facingSign: -1);
      final game = await _waitForMountedSprite(tester, actor);
      final home = actor.position.clone();
      final animation = actor.playHurt(sourceFacingSign: 1);

      await _pumpFrames(tester, game, 5);
      expect(actor.position.x, greaterThan(home.x + 20));
      expect(actor.combatVisualOffset.x, greaterThan(20));

      await _pumpFrames(tester, game, 17);
      await animation;
      expect(actor.position.x, closeTo(home.x, 0.001));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('KO fades and slides down over 700ms', (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1;
      final actor = _actor();
      final game = await _waitForMountedSprite(tester, actor);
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
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
