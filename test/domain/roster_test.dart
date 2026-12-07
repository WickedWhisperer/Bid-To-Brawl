import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/domain/roster.dart';

void main() {
  test('every character has a unique id', () {
    final ids = roster.map((c) => c.id).toSet();
    expect(ids.length, roster.length);
  });

  test('every character has positive stats', () {
    for (final c in roster) {
      expect(c.maxHp, greaterThan(0), reason: c.name);
      expect(c.attack, greaterThan(0), reason: c.name);
      expect(c.speed, greaterThan(0), reason: c.name);
    }
  });
}
