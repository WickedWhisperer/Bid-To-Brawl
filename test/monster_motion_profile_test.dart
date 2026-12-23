import 'package:bid_to_brawl/game/monster_motion_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonsterMotionProfile', () {
    test('all roster members have distinct idle and attack timing', () {
      const ids = [
        'pyroclaw',
        'tideguard',
        'briarhide',
        'luxwing',
        'vexshade',
        'cinderdart',
      ];
      final profiles = ids
          .map(MonsterMotionProfile.forMonster)
          .toList();

      expect(profiles.map((p) => p.breathPeriodSec).toSet(), hasLength(6));
      expect(profiles.map((p) => p.lungeSec).toSet(), hasLength(6));
      expect(profiles.map((p) => p.castDurationSec).toSet(), hasLength(6));
      expect(profiles.every((p) => p.reachFactor > 0), isTrue);
      expect(profiles.every((p) => p.hurtDuration > 0), isTrue);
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
