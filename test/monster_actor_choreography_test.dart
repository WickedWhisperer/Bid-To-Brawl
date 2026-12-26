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

void main() {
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

      // At the middle of the travel beat the actor has moved forward and
      // visibly rises on the small normal-attack arc.
      actor.update(0.372);
      expect(actor.combatVisualOffset.x, greaterThan(20));
      expect(actor.combatVisualOffset.y, lessThan(-15));
      expect(actor.position.x, home.x);
      expect(actor.position.y, home.y);

      actor.update(0.18);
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

    test('heavy attack has an explicit high leap, not a normal lunge', () async {
      final actor = _actor();
      final animation = actor.playAttackLunge(Vector2(700, 300), isHeavy: true);

      expect(actor.combatAnimationName, 'leap');
      actor.update(0.482);

      expect(actor.combatVisualOffset.x, greaterThan(20));
      expect(actor.combatVisualOffset.y, lessThan(-240));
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
