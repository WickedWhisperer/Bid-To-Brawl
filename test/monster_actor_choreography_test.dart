import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:bid_to_brawl/game/components/monster_actor.dart';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

MonsterActor _actor({double facingSign = 1}) => MonsterActor(
  monsterId: 'pyroclaw',
  name: 'Pyroclaw',
  elementColor: const Color(0xfff05a24),
  facingSign: facingSign,
  actorScale: 1,
  isBoss: false,
  position: Vector2(100, 300),
);

Future<ui.Rect> _paintedBounds(MonsterActor actor) async {
  const width = 700;
  const height = 700;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..translate(250, 100);
  actor.render(canvas);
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

  group('visible compact combat choreography', () {
    test('ordinary attack visibly winds up, lunges, impacts and returns', () async {
      final actor = _actor();
      var impacts = 0;
      final home = actor.position.clone();

      final animation = actor.playAttackLunge(
        Vector2(700, 300),
        onImpact: () => impacts++,
      );

      actor.update(0.11);
      expect(actor.combatAnimationName, 'lunge');
      expect(actor.combatVisualOffset.x, lessThan(-10));
      expect(actor.position.x, home.x);
      expect(actor.position.y, home.y);

      // Sample through the eased travel beat and capture the apex of the
      // normal lunge arc, rather than assuming elapsed-time midpoint = apex.
      actor.update(0.11); // complete the wind-up before sampling the dash
      var minimumLungeY = 0.0;
      for (var frame = 0; frame < 20; frame++) {
        actor.update(0.0165);
        minimumLungeY = math.min(
          minimumLungeY,
          actor.combatVisualOffset.y,
        );
      }
      expect(actor.combatVisualOffset.x, greaterThan(20));
      expect(minimumLungeY, closeTo(-20, 1.5));
      expect(actor.position.x, home.x);
      expect(actor.position.y, home.y);

      actor.update(0.12);
      expect(actor.hasFiredCombatImpact, isTrue);
      expect(impacts, 1);

      actor.update(0.6);
      await animation;
      expect(actor.combatAnimationName, 'none');
      expect(actor.combatVisualOffset.x, closeTo(0, 0.001));
      expect(actor.combatVisualOffset.y, closeTo(0, 0.001));
      expect(actor.position.x, home.x);
      expect(actor.position.y, home.y);
      expect(impacts, 1);
    });

    test('wind-up moves the pixels painted by the custom actor renderer', () async {
      final actor = _actor();
      final before = await _paintedBounds(actor);
      final animation = actor.playAttackLunge(Vector2(700, 300));
      actor.update(0.11);
      final duringWindUp = await _paintedBounds(actor);

      expect(duringWindUp.left, lessThan(before.left - 4));
      expect(actor.combatVisualOffset.x, lessThan(-10));

      actor.update(1.0);
      await animation;
    });

    test('heavy attack has an explicit high leap, not a normal lunge', () async {
      final actor = _actor();
      final animation = actor.playAttackLunge(Vector2(700, 300), isHeavy: true);

      expect(actor.combatAnimationName, 'leap');
      actor.update(0.22); // finish the 20% wind-up before sampling travel
      var minimumLeapY = 0.0;
      for (var frame = 0; frame < 20; frame++) {
        actor.update(0.0165);
        minimumLeapY = math.min(
          minimumLeapY,
          actor.combatVisualOffset.y,
        );
      }

      expect(actor.combatVisualOffset.x, greaterThan(20));
      expect(minimumLeapY, closeTo(-252, 3));
      expect(actor.position.x, 100);
      expect(actor.position.y, 300);

      actor.update(0.75);
      await animation;
      expect(actor.combatVisualOffset.y, closeTo(0, 0.001));
    });

    test('cast visibly lifts and jerks forward before its impact callback', () async {
      final actor = _actor();
      final homeHead = actor.headAnchor.clone();
      var impacts = 0;
      final animation = actor.playCast(
        onImpact: () => impacts++,
      );

      actor.update(0.44);
      expect(actor.combatAnimationName, 'cast');
      expect(actor.headAnchor.y, lessThan(homeHead.y));
      expect(impacts, 0);

      actor.update(0.11);
      expect(actor.footAnchor.x, closeTo(125, 0.1));
      expect(actor.hasFiredCombatImpact, isTrue);
      expect(impacts, 1);

      actor.update(0.6);
      await animation;
      expect(actor.combatVisualOffset.x, closeTo(0, 0.001));
      expect(actor.position.x, 100);
      expect(impacts, 1);
    });

    test('AoE cast releases projectiles before the shared impact beat', () async {
      final actor = _actor();
      var releases = 0;
      var impacts = 0;
      final animation = actor.playAoeCast(
        onRelease: () => releases++,
        onImpact: () => impacts++,
      );

      actor.update(0.275);
      expect(releases, 1);
      expect(impacts, 0);

      actor.update(0.275);
      expect(releases, 1);
      expect(impacts, 1);
      expect(actor.hasFiredCombatImpact, isTrue);

      actor.update(0.55);
      await animation;
      expect(actor.combatAnimationName, 'none');
      expect(releases, 1);
      expect(impacts, 1);
    });

    test('target recoil is painted locally without moving its world anchor', () async {
      final actor = _actor(facingSign: -1);
      final home = actor.position.clone();
      final animation = actor.playHurt(sourceFacingSign: 1);

      actor.update(0.08);
      expect(actor.combatVisualOffset.x, greaterThan(20));
      expect(actor.position.x, home.x);
      expect(actor.position.y, home.y);

      actor.update(0.3);
      await animation;
      expect(actor.combatVisualOffset.x, closeTo(0, 0.001));
      expect(actor.position.x, home.x);
      expect(actor.position.y, home.y);
    });
  });
}
