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
    expect(boss.scale, greaterThan(1));
  });

  test('regular formations use depth-based scale tokens', () {
    final back = BattleFormation.slotFor(
      team: 0,
      index: 0,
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

    expect(front.scale, greaterThan(back.scale));
    expect(back.position.x, lessThan(640));
  });
  test('formation expands proportionally on wider landscape canvases', () {
    final base = Vector2(230, 365);
    final standard = BattleFormation.adaptToWorldWidth(base, 1280);
    final wide = BattleFormation.adaptToWorldWidth(base, 1600);

    expect(standard.x, 230);
    expect(wide.x, 287.5);
    expect(wide.y, 365);
  });
}
