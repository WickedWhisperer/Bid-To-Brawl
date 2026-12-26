import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/game/combat_animation_style.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('compact combat animation classification', () {
    test('ordinary single-enemy moves use a lunge', () {
      expect(
        classifyCombatAnimationStyle(
          targetType: TargetType.singleEnemy,
          powerMult: 1.29,
        ),
        CombatAnimationStyle.lunge,
      );
    });

    test('single-target status-only moves still use a lunge', () {
      expect(
        classifyCombatAnimationStyle(
          targetType: TargetType.singleEnemy,
          powerMult: 0,
        ),
        CombatAnimationStyle.lunge,
      );
    });

    test('status-only area moves still use the AoE cast sequence', () {
      expect(
        classifyCombatAnimationStyle(
          targetType: TargetType.allEnemies,
          powerMult: 0,
        ),
        CombatAnimationStyle.cast,
      );
    });

    test('single-enemy moves at the heavy threshold use a leap', () {
      expect(
        classifyCombatAnimationStyle(
          targetType: TargetType.singleEnemy,
          powerMult: 1.3,
        ),
        CombatAnimationStyle.leap,
      );
    });

    test('all-enemy moves use a cast even when their power is high', () {
      expect(
        classifyCombatAnimationStyle(
          targetType: TargetType.allEnemies,
          powerMult: 1.65,
        ),
        CombatAnimationStyle.cast,
      );
    });

    test('self and ally support moves use the buff choreography', () {
      for (final targetType in [
        TargetType.self,
        TargetType.singleAlly,
        TargetType.allAllies,
      ]) {
        expect(
          classifyCombatAnimationStyle(
            targetType: targetType,
            powerMult: 0,
          ),
          CombatAnimationStyle.buff,
        );
      }
    });
  });
}
