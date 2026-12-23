import 'dart:math';

import 'package:bid_to_brawl/battle/action_controller.dart';
import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/damage_calc.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';

/// A small tactical controller suitable for both the rival and Broker AI.
final class AIController implements ActionController {
  AIController({Random? random}) : random = random ?? Random();

  final Random random;

  @override
  BattleAction chooseAction(BattleEngine engine) {
    final actor = engine.currentUnit;
    if (actor == null || !actor.isAlive) {
      return BattleAction.recharge();
    }
    var bestScore = double.negativeInfinity;
    BattleAction? best;
    for (var i = 0; i <= BattleEngine.specialSkillIndex; i++) {
      if (!engine.isSkillUsable(i)) {
        continue;
      }
      final move = engine.getSkillMove(i);
      if (move == null) {
        continue;
      }
      for (final ids in engine.getValidTargets(i)) {
        var score = _score(engine, move, ids);
        if (i == BattleEngine.specialSkillIndex) {
          score += 20;
        }
        score *= 0.9 + random.nextDouble() * 0.2;
        if (score > bestScore) {
          bestScore = score;
          best = BattleAction.skill(i, ids);
        }
      }
    }
    if (best == null) {
      return BattleAction.recharge();
    }
    if (actor.stamina < 20 && bestScore < 12 && random.nextDouble() < 0.35) {
      return BattleAction.recharge();
    }
    return best;
  }

  double _score(BattleEngine engine, MoveDef move, List<String> ids) {
    final actor = engine.currentUnit!;
    var score = 1.0;
    var viableTargets = 0;
    var damagedTargets = 0;
    for (final id in ids) {
      final target = engine.unitById(id);
      if (target == null || !target.isAlive) {
        continue;
      }
      viableTargets++;
      final ally = target.team == actor.team;
      if (move.powerMult > 0 && !ally) {
        final mult = engine.gameData.getElementMultiplier(
          move.element,
          target.monsterDef.element,
        );
        final damage = DamageCalc.calculateDamage(
          atk: actor.atk,
          powerMult: move.powerMult,
          elemMult: mult,
          attackerEmpowered: actor.empowerTurns > 0,
          varianceOverride: 1.0,
        );
        score += damage / 20;
        if (damage >= target.hp + target.shield) {
          score += 100;
        }
        if (DamageCalc.isWeak(mult)) {
          score *= 1.5;
        }
        if (DamageCalc.isResist(mult)) {
          score *= 0.5;
        }
        damagedTargets++;
      }
      if (move.statusType == StatusType.stun && !ally) {
        if (target.stunTurns == 0 && !target.isStunImmune) {
          score += 22;
        } else if (!(move.powerMult > 0 &&
            DamageCalc.calculateDamage(
                  atk: actor.atk,
                  powerMult: move.powerMult,
                  elemMult: engine.gameData.getElementMultiplier(
                    move.element,
                    target.monsterDef.element,
                  ),
                  attackerEmpowered: actor.empowerTurns > 0,
                  varianceOverride: 1,
                ) >=
                target.hp + target.shield)) {
          score -= 80;
        }
      }
      if (move.statusType == StatusType.burn &&
          !ally &&
          target.burnTurns == 0 &&
          target.hp > target.maxHp * .4) {
        score += 12;
      }
      if ((move.healPercent > 0 ||
              move.shieldPercent > 0 ||
              move.statusType == StatusType.shield) &&
          ally) {
        final hpRatio = target.hp / target.maxHp;
        if (move.healPercent > 0) {
          score += hpRatio < .5
              ? 32
              : hpRatio >= 1
              ? -60
              : 6;
        }
        if (move.shieldPercent > 0) {
          score += hpRatio < .5 ? 24 : 8;
        }
      }
      if (move.statusType == StatusType.empower &&
          target.instanceId == actor.instanceId &&
          actor.empowerTurns == 0 &&
          actor.hp >= actor.maxHp * .55) {
        score += 18;
      }
      if (move.staminaRestore > 0 && ally && target.stamina < 50) {
        score += 8;
      }
    }
    if (move.targetType.name == 'allEnemies' && damagedTargets > 1) {
      score += 8 * (damagedTargets - 1);
    }
    if (viableTargets == 0) {
      return double.negativeInfinity;
    }
    return score;
  }
}
