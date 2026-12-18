import 'dart:math';

/// Pure combat math helpers.
abstract final class DamageCalc {
  static int calculateDamage({
    required int atk,
    required double powerMult,
    required double elemMult,
    required bool attackerEmpowered,
    Random? random,
    double? varianceOverride,
  }) {
    final variance = varianceOverride ??
        (0.95 + (random ?? Random()).nextDouble() * 0.10);
    final buffMult = attackerEmpowered ? 1.25 : 1.0;
    return max(1, (atk * powerMult * elemMult * buffMult * variance).round());
  }

  static int maxShieldFor(int maxHp) => (maxHp * 0.50).round();

  static int calcShieldAmount(int maxHp, double shieldPercent) =>
      (maxHp * shieldPercent).round();

  static int calcHealAmount(int maxHp, double healPercent) =>
      (maxHp * healPercent).round();

  static int calcBurnDamage(int maxHp) => max(1, (maxHp * 0.10).round());

  static ({int absorbed, int hpDamage, int remainingShield})
      applyShieldAbsorption({
    required int incomingDamage,
    required int currentShield,
  }) {
    final damage = max(0, incomingDamage);
    final shield = max(0, currentShield);
    final absorbed = min(damage, shield);
    return (
      absorbed: absorbed,
      hpDamage: damage - absorbed,
      remainingShield: shield - absorbed,
    );
  }

  static bool isWeak(double elemMult) => elemMult >= 1.5;
  static bool isResist(double elemMult) => elemMult <= 0.5;
}
