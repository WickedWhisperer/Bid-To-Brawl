import 'package:bid_to_brawl/data/models/status_type.dart';

/// Presentation choreography copied from the compact battle implementation.
///
/// This is deliberately independent from combat resolution: it only selects
/// which visual sequence the Flame actors should play for a move.
enum CombatAnimationStyle { lunge, leap, cast, buff }

CombatAnimationStyle classifyCombatAnimationStyle({
  required TargetType targetType,
  required double powerMult,
}) => switch (targetType) {
  TargetType.allEnemies => CombatAnimationStyle.cast,
  TargetType.singleEnemy =>
    powerMult >= 1.3 ? CombatAnimationStyle.leap : CombatAnimationStyle.lunge,
  TargetType.self || TargetType.singleAlly || TargetType.allAllies =>
    CombatAnimationStyle.buff,
};
