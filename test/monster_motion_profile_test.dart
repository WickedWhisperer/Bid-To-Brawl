import 'package:bid_to_brawl/game/monster_motion_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonsterMotionProfile', () {
    test('monsters of the same silhouette family share idle motion', () {
      final lizardA = MonsterMotionProfile.forMonster('pyroclaw');
      final lizardB = MonsterMotionProfile.forMonster('cinderdart');
      final largeA = MonsterMotionProfile.forMonster('tideguard');
      final largeB = MonsterMotionProfile.forMonster('briarhide');
      final boss = MonsterMotionProfile.forMonster('dreadmonarch', isBoss: true);
      final agileA = MonsterMotionProfile.forMonster('luxwing');
      final agileB = MonsterMotionProfile.forMonster('vexshade');

      void expectSameIdle(MonsterMotionProfile a, MonsterMotionProfile b) {
        expect(a.breathPeriodSec, b.breathPeriodSec);
        expect(a.groundBobPx, b.groundBobPx);
        expect(a.breathScaleY, b.breathScaleY);
        expect(a.breathScaleX, b.breathScaleX);
        expect(a.hoverFrequency, b.hoverFrequency);
        expect(a.hoverAmplitude, b.hoverAmplitude);
        expect(a.swayFrequency, b.swayFrequency);
        expect(a.idleSway, b.idleSway);
      }

      expectSameIdle(lizardA, lizardB);
      expectSameIdle(largeA, largeB);
      expectSameIdle(largeA, boss);
      expectSameIdle(agileA, agileB);
      expect(lizardA.lungeSec, isNot(lizardB.lungeSec));
      expect(agileA.hoverAmplitude, greaterThan(largeA.hoverAmplitude));
    });

    test('all monsters retain valid attack and cast timing', () {
      const ids = [
        'pyroclaw', 'tideguard', 'briarhide',
        'luxwing', 'vexshade', 'cinderdart', 'dreadmonarch',
      ];
      for (final id in ids) {
        final profile = MonsterMotionProfile.forMonster(id);
        expect(profile.lungeSec, greaterThan(0));
        expect(profile.castDurationSec, greaterThan(0));
        expect(profile.reachFactor, greaterThan(0));
        expect(profile.hurtDuration, greaterThan(0));
      }
    });

    test(
      'Luxwing has a stronger aerial hover and swoop than grounded units',
      () {
      final luxwing = MonsterMotionProfile.forMonster('luxwing');
      final pyroclaw = MonsterMotionProfile.forMonster('pyroclaw');

      expect(luxwing.hoverAmplitude, greaterThan(pyroclaw.hoverAmplitude));
        expect(luxwing.lungeArcPx, greaterThan(pyroclaw.lungeArcPx));
      },
    );

    test('Dreadmonarch uses a heavier slower boss motion profile', () {
      final boss = MonsterMotionProfile.forMonster(
        'dreadmonarch',
        isBoss: true,
      );
      final cinderdart = MonsterMotionProfile.forMonster('cinderdart');

      expect(boss.breathPeriodSec, greaterThan(cinderdart.breathPeriodSec));
      expect(boss.lungeSec, greaterThan(cinderdart.lungeSec));
      expect(boss.lungeArcPx, lessThan(cinderdart.lungeArcPx));
      expect(boss.attackSquashY, greaterThan(cinderdart.attackSquashY));
    });

    test('unknown monsters receive a safe default profile', () {
      final fallback = MonsterMotionProfile.forMonster('unknown');
      final standard = MonsterMotionProfile.forMonster('pyroclaw');

      expect(fallback.breathPeriodSec, standard.breathPeriodSec);
      expect(fallback.reachFactor, greaterThan(0));
    });
  });
}
