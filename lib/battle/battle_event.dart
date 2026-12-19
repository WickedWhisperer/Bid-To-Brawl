import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';

sealed class BattleEvent {
  const BattleEvent();
}

final class RoundStarted extends BattleEvent {
  const RoundStarted(this.roundNumber, this.turnOrderIds);
  final int roundNumber;
  final List<String> turnOrderIds;
}

final class TurnStarted extends BattleEvent {
  const TurnStarted(this.unitId, this.stamina, this.cooldowns);
  final String unitId;
  final int stamina;
  final Map<String, int> cooldowns;
}

final class BurnTicked extends BattleEvent {
  const BurnTicked(this.unitId, this.damage, this.remainingHp, this.turnsLeft);
  final String unitId;
  final int damage;
  final int remainingHp;
  final int turnsLeft;
}

final class UnitStunned extends BattleEvent {
  const UnitStunned(this.unitId, {required this.stunImmuneGranted});
  final String unitId;
  final bool stunImmuneGranted;
}

final class MoveUsed extends BattleEvent {
  const MoveUsed(
    this.actorId,
    this.moveId,
    this.moveName,
    this.element,
    this.targetIds,
  );
  final String actorId;
  final String moveId;
  final String moveName;
  final ElementType element;
  final List<String> targetIds;
}

final class DamageDealt extends BattleEvent {
  const DamageDealt(
    this.actorId,
    this.targetId,
    this.rawDamage,
    this.absorbed,
    this.hpDamage,
    this.remainingHp,
    this.remainingShield,
    this.elemMult, {
    required this.isWeak,
    required this.isResist,
  });
  final String actorId;
  final String targetId;
  final int rawDamage;
  final int absorbed;
  final int hpDamage;
  final int remainingHp;
  final int remainingShield;
  final double elemMult;
  final bool isWeak;
  final bool isResist;
}

final class HealApplied extends BattleEvent {
  const HealApplied(this.actorId, this.targetId, this.amount, this.remainingHp);
  final String actorId;
  final String targetId;
  final int amount;
  final int remainingHp;
}

final class StaminaRestored extends BattleEvent {
  const StaminaRestored(
    this.actorId,
    this.targetId,
    this.amount,
    this.remainingStamina,
  );
  final String actorId;
  final String targetId;
  final int amount;
  final int remainingStamina;
}

final class StatusApplied extends BattleEvent {
  const StatusApplied(
    this.actorId,
    this.targetId,
    this.status,
    this.duration,
    this.shieldValue,
    this.blockedByImmunity,
  );
  final String actorId;
  final String targetId;
  final StatusType status;
  final int duration;
  final int shieldValue;
  final bool blockedByImmunity;
}

final class UnitRecharged extends BattleEvent {
  const UnitRecharged(this.unitId, this.restored, this.remainingStamina);
  final String unitId;
  final int restored;
  final int remainingStamina;
}

final class UnitKO extends BattleEvent {
  const UnitKO(this.unitId, this.team);
  final String unitId;
  final int team;
}

final class BattleEnded extends BattleEvent {
  const BattleEnded(
    this.winnerTeam,
    this.turnsTaken,
    this.totalPlayerDamage,
    this.survivingP1Count,
  );
  final int winnerTeam;
  final int turnsTaken;
  final int totalPlayerDamage;
  final int survivingP1Count;
}

/// A requested player or AI action.
final class BattleAction {
  BattleAction._({
    required this.skillIndex,
    required this.isRecharge,
    required List<String> targetIds,
  }) : targetIds = List<String>.unmodifiable(targetIds);

  factory BattleAction.recharge() =>
      BattleAction._(skillIndex: null, isRecharge: true, targetIds: const []);

  factory BattleAction.skill(int index, List<String> targetIds) =>
      BattleAction._(
        skillIndex: index,
        isRecharge: false,
        targetIds: targetIds,
      );

  final int? skillIndex;
  final bool isRecharge;
  final List<String> targetIds;
}
