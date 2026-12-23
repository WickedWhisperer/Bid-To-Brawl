import 'package:flutter/foundation.dart';

/// Shared whole-sprite animation tuning for the three monster silhouettes.
///
/// Each monster uses a flattened PNG, so animation stays restrained:
/// breathing/hover for idle, a short lunge for one target, and a lift/glow
/// for AOE. There are no skeletal rigs or per-monster frame sequences.
@immutable
class MonsterMotionProfile {
  const MonsterMotionProfile({
    required this.breathPeriodSec, required this.groundBobPx,
    required this.breathScaleY, required this.breathScaleX,
    required this.hoverFrequency, required this.hoverAmplitude,
    required this.swayFrequency, required this.idleSway,
    required this.castDurationSec, required this.castLiftPx,
    required this.castStretchY, required this.castSquashX,
    required this.windUpSec, required this.lungeSec,
    required this.windUpDistance, required this.lungeArcPx,
    required this.reachFactor, required this.attackSquashY,
    required this.attackStretchX, required this.attackTilt,
    required this.impactStretchX, required this.impactSquashY,
    required this.impactTilt, required this.aoeWindUpRatio,
    required this.aoeImpactRatio, required this.aoeLiftMultiplier,
    required this.hurtDuration, required this.hurtDistance,
    required this.hurtTilt, required this.hurtImpactSquash,
    required this.hurtKnockbackMultiplier, required this.hurtLiftPx,
    required this.victoryHopPx, required this.victoryStretchY,
    required this.victorySquashX,
  });

  final double breathPeriodSec, groundBobPx, breathScaleY, breathScaleX;
  final double hoverFrequency, hoverAmplitude, swayFrequency, idleSway;
  final double castDurationSec, castLiftPx, castStretchY, castSquashX;
  final double windUpSec, lungeSec, windUpDistance, lungeArcPx, reachFactor;
  final double attackSquashY, attackStretchX, attackTilt;
  final double impactStretchX, impactSquashY, impactTilt;
  final double aoeWindUpRatio, aoeImpactRatio, aoeLiftMultiplier;
  final double hurtDuration, hurtDistance, hurtTilt;
  final double hurtImpactSquash, hurtKnockbackMultiplier, hurtLiftPx;
  final double victoryHopPx, victoryStretchY, victorySquashX;

  static const lizard = MonsterMotionProfile(
    breathPeriodSec: 2.0, groundBobPx: 2.0,
    breathScaleY: .035, breathScaleX: .022,
    hoverFrequency: 2.1, hoverAmplitude: 2.6,
    swayFrequency: 1.4, idleSway: .020,
    castDurationSec: .50, castLiftPx: 14, castStretchY: .09, castSquashX: .05,
    windUpSec: .16, lungeSec: .24, windUpDistance: 24,
    lungeArcPx: 16, reachFactor: 1.04,
    attackSquashY: .18, attackStretchX: .16, attackTilt: .16,
    impactStretchX: .12, impactSquashY: .08, impactTilt: .10,
    aoeWindUpRatio: .22, aoeImpactRatio: .76, aoeLiftMultiplier: 1.15,
    hurtDuration: .38, hurtDistance: 22, hurtTilt: .16,
    hurtImpactSquash: .10, hurtKnockbackMultiplier: 1.0, hurtLiftPx: 5,
    victoryHopPx: 21, victoryStretchY: .13, victorySquashX: .06,
  );

  static const tank = MonsterMotionProfile(
    breathPeriodSec: 3.0, groundBobPx: 1.0,
    breathScaleY: .050, breathScaleX: .030,
    hoverFrequency: 1.4, hoverAmplitude: 1.6,
    swayFrequency: .9, idleSway: .012,
    castDurationSec: .68, castLiftPx: 12, castStretchY: .09, castSquashX: .05,
    windUpSec: .24, lungeSec: .34, windUpDistance: 24,
    lungeArcPx: 5, reachFactor: .90,
    attackSquashY: .24, attackStretchX: .20, attackTilt: .10,
    impactStretchX: .15, impactSquashY: .10, impactTilt: .08,
    aoeWindUpRatio: .30, aoeImpactRatio: .80, aoeLiftMultiplier: .82,
    hurtDuration: .48, hurtDistance: 16, hurtTilt: .09,
    hurtImpactSquash: .15, hurtKnockbackMultiplier: .72, hurtLiftPx: 2,
    victoryHopPx: 14, victoryStretchY: .09, victorySquashX: .04,
  );

  static const agile = MonsterMotionProfile(
    breathPeriodSec: 2.2, groundBobPx: 2.5,
    breathScaleY: .032, breathScaleX: .020,
    hoverFrequency: 2.6, hoverAmplitude: 5.5,
    swayFrequency: 2.0, idleSway: .035,
    castDurationSec: .55, castLiftPx: 22, castStretchY: .10, castSquashX: .06,
    windUpSec: .12, lungeSec: .28, windUpDistance: 19,
    lungeArcPx: 26, reachFactor: 1.06,
    attackSquashY: .14, attackStretchX: .13, attackTilt: .16,
    impactStretchX: .10, impactSquashY: .06, impactTilt: .11,
    aoeWindUpRatio: .18, aoeImpactRatio: .72, aoeLiftMultiplier: 1.48,
    hurtDuration: .36, hurtDistance: 24, hurtTilt: .18,
    hurtImpactSquash: .08, hurtKnockbackMultiplier: 1.24, hurtLiftPx: 10,
    victoryHopPx: 24, victoryStretchY: .14, victorySquashX: .06,
  );

  static MonsterMotionProfile forMonster(String monsterId, {bool isBoss = false}) {
    if (isBoss || monsterId == 'dreadmonarch') return tank;
    return switch (monsterId) {
      'pyroclaw' || 'cinderdart' => lizard,
      'tideguard' || 'briarhide' => tank,
      'luxwing' || 'vexshade' => agile,
      _ => lizard,
    };
  }
}

/// Raises recoil slightly for consecutive impacts in one short combo.
/// The cap prevents rapid multi-target hits from launching a monster away.
double comboHurtStrength(int hitCount) {
  final extraHits = (hitCount - 1).clamp(0, 3);
  return 1.0 + extraHits * 0.16;
}
