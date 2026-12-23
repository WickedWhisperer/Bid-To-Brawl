import 'package:bid_to_brawl/game/monster_motion_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonsterMotionProfile', () {
    test('each family shares idle, single-target and AOE motion', () {
      const families = [
        ['pyroclaw', 'cinderdart'],
        ['tideguard', 'briarhide', 'dreadmonarch'],
        ['luxwing', 'vexshade'],
      ];
      for (final family in families) {
        final profiles = family.map(MonsterMotionProfile.forMonster).toList();
        final first = profiles.first;
        for (final profile in profiles.skip(1)) {
          expect(profile.breathPeriodSec, first.breathPeriodSec);
          expect(profile.groundBobPx, first.groundBobPx);
          expect(profile.breathScaleY, first.breathScaleY);
          expect(profile.breathScaleX, first.breathScaleX);
          expect(profile.hoverFrequency, first.hoverFrequency);
          expect(profile.hoverAmplitude, first.hoverAmplitude);
          expect(profile.swayFrequency, first.swayFrequency);
          expect(profile.idleSway, first.idleSway);
          expect(profile.windUpSec, first.windUpSec);
          expect(profile.lungeSec, first.lungeSec);
          expect(profile.windUpDistance, first.windUpDistance);
          expect(profile.lungeArcPx, first.lungeArcPx);
          expect(profile.reachFactor, first.reachFactor);
          expect(profile.castDurationSec, first.castDurationSec);
          expect(profile.castLiftPx, first.castLiftPx);
          expect(profile.castStretchY, first.castStretchY);
          expect(profile.castSquashX, first.castSquashX);
        }
      }
    });

    test('agile flyers hover and swoop more than grounded families', () {
      expect(MonsterMotionProfile.agile.hoverAmplitude,
          greaterThan(MonsterMotionProfile.tank.hoverAmplitude));
      expect(MonsterMotionProfile.agile.lungeArcPx,
          greaterThan(MonsterMotionProfile.lizard.lungeArcPx));
    });

    test('every roster member resolves to a valid family profile', () {
      const ids = [
        'pyroclaw', 'tideguard', 'briarhide',
        'luxwing', 'vexshade', 'cinderdart', 'dreadmonarch',
      ];
      for (final id in ids) {
        final profile = MonsterMotionProfile.forMonster(id);
        expect(profile.lungeSec, greaterThan(0));
        expect(profile.castDurationSec, greaterThan(0));
        expect(profile.reachFactor, greaterThan(0));
      }
    });
  });
}
