import 'dart:math' as math;

import 'package:bid_to_brawl/core/constants.dart';
import 'package:flame/components.dart';

typedef FormationSlot = ({Vector2 position, double scale});

/// The only source of truth for actor positions, perspective and depth scale.
abstract final class BattleFormation {
  /// Maps a virtual arena point through the same cover transform as its
  /// background, then into the contained Flame world.
  static Vector2 adaptToViewport(
    Vector2 base, {
    required Vector2 viewportSize,
    required double worldScale,
    required String backgroundId,
  }) {
    final backgroundScale = math.max(
      viewportSize.x / virtualWidth,
      viewportSize.y / virtualHeight,
    );
    final backgroundOffsetX =
        (viewportSize.x - virtualWidth * backgroundScale) / 2;
    final backgroundOffsetY =
        (viewportSize.y - virtualHeight * backgroundScale) / 2;
    final worldOffsetX =
        (viewportSize.x - (viewportSize.x / worldScale) * worldScale) / 2;
    final worldOffsetY =
        (viewportSize.y - virtualHeight * worldScale) / 2;
    final groundOffset = switch (backgroundId) {
      'dawn_meadow' => 16.0,
      'dusk_canyon' => 20.0,
      'storm_sanctum' => 28.0,
      _ => 16.0,
    };

    return Vector2(
      (base.x * backgroundScale + backgroundOffsetX - worldOffsetX) /
          worldScale,
      ((base.y + groundOffset) * backgroundScale +
              backgroundOffsetY -
              worldOffsetY) /
          worldScale,
    );
  }

  static FormationSlot slotFor({
    required int team,
    required int index,
    required int count,
    required bool hasBoss,
    required bool isBoss,
  }) {
    if (team == 1 && hasBoss && count >= 3) {
      if (isBoss) {
        // Give the non-playable final boss a true boss-scale silhouette.
        return (position: Vector2(980, 500), scale: 1.8);
      }
      final minionPosition = index == 1
          ? Vector2(805, 430)
          : Vector2(1135, 555);
      return (position: minionPosition, scale: .92);
    }

    final slots = team == 0
        ? CombatLayout.playerSlots
        : CombatLayout.enemySlots;
    final slotIndex = switch (count) {
      <= 1 => 1,
      2 => index + 1,
      _ => index.clamp(0, slots.length - 1),
    };
    final safeIndex = slotIndex.clamp(0, slots.length - 1);
    final (x, y, scale) = slots[safeIndex];
    return (position: Vector2(x, y), scale: scale);
  }
}
