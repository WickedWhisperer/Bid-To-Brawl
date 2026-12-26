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
    required this.heavyLungeArcPx, required this.reachFactor, required this.attackSquashY,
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
  final double windUpSec, lungeSec, windUpDistance, lungeArcPx;
  final double heavyLungeArcPx, reachFactor; // Heavy leap is 35% of the 720px virtual arena.
  final double attackSquashY, attackStretchX, attackTilt;
  final double impactStretchX, impactSquashY, impactTilt;
  final double aoeWindUpRatio, aoeImpactRatio, aoeLiftMultiplier;
  final double hurtDuration, hurtDistance, hurtTilt;
  final double hurtImpactSquash, hurtKnockbackMultiplier, hurtLiftPx;
  final double victoryHopPx, victoryStretchY, victorySquashX;

  /// Flight time between the AoE release beat and its impact beat.
  // Compact battle.dart sends projectiles from t=.25 to the .50 impact
  // point on its shared 1.1s animation timeline.
  double get aoeProjectileFlightSec => 1.1 * (0.50 - 0.25);

  static const lizard = MonsterMotionProfile(
    breathPeriodSec: 2.0, groundBobPx: 2.0,
    breathScaleY: .035, breathScaleX: .022,
    hoverFrequency: 2.1, hoverAmplitude: 2.6,
    swayFrequency: 1.4, idleSway: .020,
    castDurationSec: .70, castLiftPx: 25, castStretchY: .17, castSquashX: .10,
    windUpSec: .24, lungeSec: .38, windUpDistance: 42,
    lungeArcPx: 20, heavyLungeArcPx: 252, reachFactor: 1.12,
    attackSquashY: .22, attackStretchX: .20, attackTilt: .19,
    impactStretchX: .12, impactSquashY: .08, impactTilt: .10,
    aoeWindUpRatio: .24, aoeImpactRatio: .74, aoeLiftMultiplier: 1.48,
    hurtDuration: .38, hurtDistance: 40, hurtTilt: .30,
    hurtImpactSquash: .10, hurtKnockbackMultiplier: 1.0, hurtLiftPx: 5,
    victoryHopPx: 21, victoryStretchY: .13, victorySquashX: .06,
  );

  static const tank = MonsterMotionProfile(
    breathPeriodSec: 3.0, groundBobPx: 1.0,
    breathScaleY: .050, breathScaleX: .030,
    hoverFrequency: 1.4, hoverAmplitude: 1.6,
    swayFrequency: .9, idleSway: .012,
    castDurationSec: .88, castLiftPx: 23, castStretchY: .17, castSquashX: .10,
    windUpSec: .32, lungeSec: .46, windUpDistance: 42,
    lungeArcPx: 20, heavyLungeArcPx: 252, reachFactor: .98,
    attackSquashY: .27, attackStretchX: .24, attackTilt: .12,
    impactStretchX: .15, impactSquashY: .10, impactTilt: .08,
    aoeWindUpRatio: .32, aoeImpactRatio: .78, aoeLiftMultiplier: 1.18,
    hurtDuration: .48, hurtDistance: 54, hurtTilt: .30,
    hurtImpactSquash: .15, hurtKnockbackMultiplier: .72, hurtLiftPx: 2,
    victoryHopPx: 14, victoryStretchY: .09, victorySquashX: .04,
  );

  static const agile = MonsterMotionProfile(
    breathPeriodSec: 2.2, groundBobPx: 2.5,
    breathScaleY: .032, breathScaleX: .020,
    hoverFrequency: 2.6, hoverAmplitude: 5.5,
    swayFrequency: 2.0, idleSway: .035,
    castDurationSec: .76, castLiftPx: 34, castStretchY: .19, castSquashX: .10,
    windUpSec: .20, lungeSec: .40, windUpDistance: 36,
    lungeArcPx: 20, heavyLungeArcPx: 252, reachFactor: 1.14,
    attackSquashY: .18, attackStretchX: .17, attackTilt: .19,
    impactStretchX: .10, impactSquashY: .06, impactTilt: .11,
    aoeWindUpRatio: .20, aoeImpactRatio: .70, aoeLiftMultiplier: 1.78,
    hurtDuration: .36, hurtDistance: 32, hurtTilt: .30,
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
