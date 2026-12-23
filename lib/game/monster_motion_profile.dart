import 'package:flutter/foundation.dart';

/// Tuned whole-sprite motion for the current single-image monster artwork.
///
/// These profiles intentionally change only presentation. They do not alter
/// hitboxes, turn timing, damage, or battle rules.
@immutable
class MonsterMotionProfile {
  const MonsterMotionProfile({
    required this.breathPeriodSec,
    required this.groundBobPx,
    required this.breathScaleY,
    required this.breathScaleX,
    required this.hoverFrequency,
    required this.hoverAmplitude,
    required this.swayFrequency,
    required this.idleSway,
    required this.castDurationSec,
    required this.castLiftPx,
    required this.castStretchY,
    required this.castSquashX,
    required this.windUpSec,
    required this.lungeSec,
    required this.windUpDistance,
    required this.lungeArcPx,
    required this.reachFactor,
    required this.attackSquashY,
    required this.attackStretchX,
    required this.attackTilt,
    required this.impactStretchX,
    required this.impactSquashY,
    required this.impactTilt,
    required this.hurtDuration,
    required this.hurtDistance,
    required this.hurtTilt,
    required this.victoryHopPx,
    required this.victoryStretchY,
    required this.victorySquashX,
  });

  final double breathPeriodSec;
  final double groundBobPx;
  final double breathScaleY;
  final double breathScaleX;
  final double hoverFrequency;
  final double hoverAmplitude;
  final double swayFrequency;
  final double idleSway;
  final double castDurationSec;
  final double castLiftPx;
  final double castStretchY;
  final double castSquashX;
  final double windUpSec;
  final double lungeSec;
  final double windUpDistance;
  final double lungeArcPx;
  final double reachFactor;
  final double attackSquashY;
  final double attackStretchX;
  final double attackTilt;
  final double impactStretchX;
  final double impactSquashY;
  final double impactTilt;
  final double hurtDuration;
  final double hurtDistance;
  final double hurtTilt;
  final double victoryHopPx;
  final double victoryStretchY;
  final double victorySquashX;

  static const _pyroclaw = MonsterMotionProfile(
    castDurationSec: .56, castLiftPx: 12, castStretchY: .09, castSquashX: .05,
    breathPeriodSec: 2.1, groundBobPx: 1.4, breathScaleY: .050,
    breathScaleX: .028, hoverFrequency: 2.0, hoverAmplitude: 2.2,
    swayFrequency: 1.1, idleSway: .012, windUpSec: .22, lungeSec: .27,
    windUpDistance: 34, lungeArcPx: 8, reachFactor: 1,
    attackSquashY: .20, attackStretchX: .18, attackTilt: .15,
    impactStretchX: .12, impactSquashY: .08, impactTilt: .10,
    hurtDuration: .38, hurtDistance: 21, hurtTilt: .17,
    victoryHopPx: 20, victoryStretchY: .13, victorySquashX: .06,
  );

  static const _tideguard = MonsterMotionProfile(
    castDurationSec: .64, castLiftPx: 18, castStretchY: .07, castSquashX: .04,
    breathPeriodSec: 2.8, groundBobPx: 2.0, breathScaleY: .035,
    breathScaleX: .020, hoverFrequency: 1.7, hoverAmplitude: 2.8,
    swayFrequency: 1.5, idleSway: .034, windUpSec: .18, lungeSec: .32,
    windUpDistance: 28, lungeArcPx: 20, reachFactor: .96,
    attackSquashY: .13, attackStretchX: .12, attackTilt: .08,
    impactStretchX: .09, impactSquashY: .06, impactTilt: .06,
    hurtDuration: .40, hurtDistance: 18, hurtTilt: .11,
    victoryHopPx: 16, victoryStretchY: .10, victorySquashX: .05,
  );

  static const _briarhide = MonsterMotionProfile(
    castDurationSec: .70, castLiftPx: 8, castStretchY: .11, castSquashX: .06,
    breathPeriodSec: 3.3, groundBobPx: .8, breathScaleY: .060,
    breathScaleX: .034, hoverFrequency: 1.4, hoverAmplitude: 1.5,
    swayFrequency: .8, idleSway: .009, windUpSec: .26, lungeSec: .31,
    windUpDistance: 24, lungeArcPx: 5, reachFactor: .90,
    attackSquashY: .23, attackStretchX: .20, attackTilt: .11,
    impactStretchX: .15, impactSquashY: .10, impactTilt: .08,
    hurtDuration: .43, hurtDistance: 15, hurtTilt: .09,
    victoryHopPx: 13, victoryStretchY: .09, victorySquashX: .04,
  );

  static const _luxwing = MonsterMotionProfile(
    castDurationSec: .62, castLiftPx: 25, castStretchY: .13, castSquashX: .07,
    breathPeriodSec: 2.4, groundBobPx: 1.8, breathScaleY: .030,
    breathScaleX: .018, hoverFrequency: 2.6, hoverAmplitude: 7.5,
    swayFrequency: 1.8, idleSway: .028, windUpSec: .13, lungeSec: .34,
    windUpDistance: 18, lungeArcPx: 34, reachFactor: 1.04,
    attackSquashY: .10, attackStretchX: .10, attackTilt: .12,
    impactStretchX: .08, impactSquashY: .05, impactTilt: .08,
    hurtDuration: .34, hurtDistance: 15, hurtTilt: .12,
    victoryHopPx: 25, victoryStretchY: .15, victorySquashX: .07,
  );

  static const _vexshade = MonsterMotionProfile(
    castDurationSec: .48, castLiftPx: 20, castStretchY: .06, castSquashX: .04,
    breathPeriodSec: 1.9, groundBobPx: 3.2, breathScaleY: .032,
    breathScaleX: .020, hoverFrequency: 2.9, hoverAmplitude: 4.0,
    swayFrequency: 2.2, idleSway: .044, windUpSec: .11, lungeSec: .21,
    windUpDistance: 20, lungeArcPx: 17, reachFactor: 1.08,
    attackSquashY: .18, attackStretchX: .16, attackTilt: .20,
    impactStretchX: .13, impactSquashY: .07, impactTilt: .14,
    hurtDuration: .35, hurtDistance: 24, hurtTilt: .19,
    victoryHopPx: 22, victoryStretchY: .12, victorySquashX: .06,
  );

  static const _cinderdart = MonsterMotionProfile(
    castDurationSec: .44, castLiftPx: 15, castStretchY: .08, castSquashX: .05,
    breathPeriodSec: 1.6, groundBobPx: 2.8, breathScaleY: .026,
    breathScaleX: .016, hoverFrequency: 3.2, hoverAmplitude: 3.2,
    swayFrequency: 2.5, idleSway: .032, windUpSec: .08, lungeSec: .18,
    windUpDistance: 15, lungeArcPx: 23, reachFactor: 1.10,
    attackSquashY: .17, attackStretchX: .18, attackTilt: .17,
    impactStretchX: .12, impactSquashY: .07, impactTilt: .12,
    hurtDuration: .32, hurtDistance: 20, hurtTilt: .17,
    victoryHopPx: 23, victoryStretchY: .14, victorySquashX: .07,
  );

  static const _dreadmonarch = MonsterMotionProfile(
    castDurationSec: .78, castLiftPx: 10, castStretchY: .14, castSquashX: .08,
    breathPeriodSec: 3.5, groundBobPx: .5, breathScaleY: .070,
    breathScaleX: .040, hoverFrequency: 1.1, hoverAmplitude: 1.0,
    swayFrequency: .65, idleSway: .008, windUpSec: .30, lungeSec: .38,
    windUpDistance: 20, lungeArcPx: 3, reachFactor: .82,
    attackSquashY: .26, attackStretchX: .22, attackTilt: .09,
    impactStretchX: .18, impactSquashY: .12, impactTilt: .07,
    hurtDuration: .48, hurtDistance: 12, hurtTilt: .07,
    victoryHopPx: 12, victoryStretchY: .08, victorySquashX: .04,
  );

  static MonsterMotionProfile forMonster(String monsterId, {bool isBoss = false}) {
    if (isBoss || monsterId == 'dreadmonarch') return _dreadmonarch;
    return switch (monsterId) {
      'pyroclaw' => _pyroclaw,
      'tideguard' => _tideguard,
      'briarhide' => _briarhide,
      'luxwing' => _luxwing,
      'vexshade' => _vexshade,
      'cinderdart' => _cinderdart,
      _ => _pyroclaw,
    };
  }
}
