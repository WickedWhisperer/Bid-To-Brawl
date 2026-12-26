import 'package:bid_to_brawl/core/constants.dart';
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
          expect(profile.heavyLungeArcPx, first.heavyLungeArcPx);
          expect(profile.reachFactor, first.reachFactor);
          expect(profile.castDurationSec, first.castDurationSec);
          expect(profile.castLiftPx, first.castLiftPx);
          expect(profile.castStretchY, first.castStretchY);
          expect(profile.castSquashX, first.castSquashX);
          expect(profile.aoeWindUpRatio, first.aoeWindUpRatio);
          expect(profile.aoeImpactRatio, first.aoeImpactRatio);
          expect(profile.aoeLiftMultiplier, first.aoeLiftMultiplier);
          expect(profile.hurtDuration, first.hurtDuration);
          expect(profile.hurtDistance, first.hurtDistance);
          expect(profile.hurtImpactSquash, first.hurtImpactSquash);
          expect(profile.hurtKnockbackMultiplier,
              first.hurtKnockbackMultiplier);
          expect(profile.hurtLiftPx, first.hurtLiftPx);
        }
      }
    });

    test('agile flyers hover more while normal lunges match compact timing', () {
      expect(MonsterMotionProfile.agile.hoverAmplitude,
          greaterThan(MonsterMotionProfile.tank.hoverAmplitude));
      expect(MonsterMotionProfile.agile.hoverAmplitude,
          greaterThan(MonsterMotionProfile.lizard.hoverAmplitude));
      expect(MonsterMotionProfile.agile.lungeArcPx, 20);
      expect(MonsterMotionProfile.tank.lungeArcPx, 20);
      expect(MonsterMotionProfile.lizard.lungeArcPx, 20);
    });

    test('AOE release and hit reactions differ by monster family', () {
      expect(MonsterMotionProfile.tank.aoeLiftMultiplier,
          lessThan(MonsterMotionProfile.lizard.aoeLiftMultiplier));
      expect(MonsterMotionProfile.agile.aoeLiftMultiplier,
          greaterThan(MonsterMotionProfile.lizard.aoeLiftMultiplier));
      expect(MonsterMotionProfile.tank.hurtKnockbackMultiplier,
          lessThan(MonsterMotionProfile.agile.hurtKnockbackMultiplier));
      expect(MonsterMotionProfile.agile.hurtLiftPx,
          greaterThan(MonsterMotionProfile.tank.hurtLiftPx));
    });

    test('combat motion profiles retain visibly stronger attack beats', () {
      for (final profile in [
        MonsterMotionProfile.lizard,
        MonsterMotionProfile.tank,
        MonsterMotionProfile.agile,
      ]) {
        expect(profile.windUpDistance, greaterThanOrEqualTo(36));
        expect(profile.windUpSec, greaterThanOrEqualTo(0.20));
        expect(profile.lungeSec, greaterThanOrEqualTo(0.38));
        expect(profile.heavyLungeArcPx, greaterThan(profile.lungeArcPx));
        expect(profile.castLiftPx, greaterThanOrEqualTo(23));
        expect(profile.castStretchY, greaterThanOrEqualTo(0.17));
        expect(profile.aoeLiftMultiplier, greaterThan(1.0));
      }
      expect(CombatTiming.koCollapseSec, 1.65);
    });

    test('single-target leap and lunge match compact viewport proportions', () {
      for (final profile in [
        MonsterMotionProfile.lizard,
        MonsterMotionProfile.tank,
        MonsterMotionProfile.agile,
      ]) {
        expect(profile.lungeArcPx, 20);
        expect(profile.heavyLungeArcPx, closeTo(252, 0.001));
        expect(profile.heavyLungeArcPx, greaterThan(200));
      }
    });

    test('compact projectile flight lasts exactly one quarter of 1.1s', () {
      expect(
        MonsterMotionProfile.lizard.aoeProjectileFlightSec,
        closeTo(0.275, 0.0001),
      );
      expect(
        MonsterMotionProfile.tank.aoeProjectileFlightSec,
        closeTo(0.275, 0.0001),
      );
      expect(
        MonsterMotionProfile.agile.aoeProjectileFlightSec,
        closeTo(0.275, 0.0001),
      );
    });

    test('successive hits build readable but capped reaction strength', () {
      expect(comboHurtStrength(1), 1.0);
      expect(comboHurtStrength(2), greaterThan(comboHurtStrength(1)));
      expect(comboHurtStrength(3), greaterThan(comboHurtStrength(2)));
      expect(comboHurtStrength(4), 1.48);
      expect(comboHurtStrength(8), 1.48);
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
        expect(profile.aoeWindUpRatio, greaterThan(0));
        expect(profile.aoeImpactRatio,
            greaterThan(profile.aoeWindUpRatio));
        expect(profile.aoeImpactRatio, lessThan(0.84));
        expect(profile.aoeProjectileFlightSec, greaterThan(0));
        expect(profile.aoeProjectileFlightSec,
            lessThan(profile.castDurationSec * 1.48));
        expect(profile.hurtDuration, greaterThan(0));
        expect(profile.hurtKnockbackMultiplier, greaterThan(0));
        expect(
          profile.hurtDistance * profile.hurtKnockbackMultiplier,
          closeTo(40, 1.5),
        );
      }
    });
  });
}
