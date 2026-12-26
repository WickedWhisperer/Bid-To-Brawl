// ignore_for_file: lines_longer_than_80_chars

import 'package:bid_to_brawl/game/battle_formation.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('boss formation keeps the boss and minions on the enemy half', () {
    final boss = BattleFormation.slotFor(
      team: 1,
      index: 0,
      count: 3,
      hasBoss: true,
      isBoss: true,
    );
    final leftMinion = BattleFormation.slotFor(
      team: 1,
      index: 1,
      count: 3,
      hasBoss: true,
      isBoss: false,
    );
    final rightMinion = BattleFormation.slotFor(
      team: 1,
      index: 2,
      count: 3,
      hasBoss: true,
      isBoss: false,
    );

    expect(boss.position.x, greaterThan(640));
    expect(leftMinion.position.x, greaterThan(640));
    expect(rightMinion.position.x, greaterThan(640));
    expect(boss.scale, greaterThan(1.7));
  });

  test('regular formation uses a visible triangle with a larger foreground fighter', () {
    final rearLeft = BattleFormation.slotFor(
      team: 0,
      index: 0,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );
    final rearRight = BattleFormation.slotFor(
      team: 0,
      index: 1,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );
    final front = BattleFormation.slotFor(
      team: 0,
      index: 2,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );

    expect(front.scale, greaterThan(rearLeft.scale));
    expect(front.scale, greaterThan(rearRight.scale));
    expect(
      (front.position.x - rearLeft.position.x).abs(),
      greaterThanOrEqualTo(180),
    );
    expect(
      (front.position.x - rearRight.position.x).abs(),
      greaterThanOrEqualTo(180),
    );
    expect(rearLeft.position.x, lessThan(640));
    expect(rearRight.position.x, lessThan(640));
  });

  test('formation follows the background cover transform on 16:9', () {
    final base = Vector2(265, 450);
    final point = BattleFormation.adaptToViewport(
      base,
      viewportSize: Vector2(1280, 720),
      worldScale: 1,
      backgroundId: 'dawn_meadow',
    );

    expect(point.x, 265);
    expect(point.y, 466);
  });

  test('formation follows the background cover transform on 20:9', () {
    final base = Vector2(265, 450);
    final point = BattleFormation.adaptToViewport(
      base,
      viewportSize: Vector2(2400, 1080),
      worldScale: 1.5,
      backgroundId: 'dawn_meadow',
    );

    expect(point.x, closeTo(331.25, 0.001));
    expect(point.y, closeTo(492.5, 0.001));
  });

  test('cover transform also accounts for narrow tablet crops', () {
    final point = BattleFormation.adaptToViewport(
      Vector2(265, 450),
      viewportSize: Vector2(960, 720),
      worldScale: 0.75,
      backgroundId: 'dawn_meadow',
    );

    expect(point.x, closeTo(140, 0.001));
    expect(point.y, closeTo(501.333, 0.01));
  });

  test('each arena receives its own ground-plane correction', () {
    final base = Vector2(265, 450);
    final meadow = BattleFormation.adaptToViewport(
      base,
      viewportSize: Vector2(1280, 720),
      worldScale: 1,
      backgroundId: 'dawn_meadow',
    );
    final canyon = BattleFormation.adaptToViewport(
      base,
      viewportSize: Vector2(1280, 720),
      worldScale: 1,
      backgroundId: 'dusk_canyon',
    );
    final sanctum = BattleFormation.adaptToViewport(
      base,
      viewportSize: Vector2(1280, 720),
      worldScale: 1,
      backgroundId: 'storm_sanctum',
    );

    expect(meadow.y, 466);
    expect(canyon.y, 470);
    expect(sanctum.y, 478);
  });
  test('front-row monsters stay above the lower action dock', () {
    final playerFront = BattleFormation.slotFor(
      team: 0,
      index: 2,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );
    final enemyFront = BattleFormation.slotFor(
      team: 1,
      index: 2,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );

    expect(playerFront.position.y, lessThanOrEqualTo(550));
    expect(enemyFront.position.y, lessThanOrEqualTo(550));
    expect(playerFront.position.x, greaterThan(250));
    expect(enemyFront.position.x, lessThan(1030));

    final playerRearRight = BattleFormation.slotFor(
      team: 0,
      index: 1,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );
    final enemyRearLeft = BattleFormation.slotFor(
      team: 1,
      index: 1,
      count: 3,
      hasBoss: false,
      isBoss: false,
    );
    expect(
      (playerFront.position.x - playerRearRight.position.x).abs(),
      greaterThanOrEqualTo(180),
    );
    expect(
      (enemyFront.position.x - enemyRearLeft.position.x).abs(),
      greaterThanOrEqualTo(180),
    );
  });
}
