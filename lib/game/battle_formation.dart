import 'package:bid_to_brawl/core/constants.dart';
import 'package:flame/components.dart';

typedef FormationSlot = ({Vector2 position, double scale});

/// The only source of truth for battle actor positions and depth scaling.
abstract final class BattleFormation {
  static Vector2 adaptToWorldWidth(Vector2 base, double worldWidth) =>
      Vector2(base.x * worldWidth / virtualWidth, base.y);

  static FormationSlot slotFor({
    required int team,
    required int index,
    required int count,
    required bool hasBoss,
    required bool isBoss,
  }) {
    if (team == 1 && hasBoss && count >= 3) {
      if (isBoss) {
        return (position: Vector2(980, 510), scale: 1.16);
      }
      final minionPosition = index == 1
          ? Vector2(825, 435)
          : Vector2(1120, 570);
      return (position: minionPosition, scale: 1);
    }

    final slots = team == 0
        ? CombatLayout.playerSlots
        : CombatLayout.enemySlots;
    final slotIndex = switch (count) {
      <= 1 => 1,
      2 => index + 1,
      _ => index.clamp(0, slots.length - 1).toInt(),
    };
    final safeIndex = slotIndex.clamp(0, slots.length - 1).toInt();
    final (x, y, scale) = slots[safeIndex];
    return (position: Vector2(x, y), scale: scale);
  }
}
