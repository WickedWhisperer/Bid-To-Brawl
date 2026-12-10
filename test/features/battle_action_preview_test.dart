import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/features/battle/battle_screen.dart';

void main() {
  group('damagePreviewSummary', () {
    test('shows remaining HP when the target survives', () {
      expect(
        damagePreviewSummary(damage: 18, targetHp: 50),
        'Estimated damage: 18 • 32 HP remaining',
      );
    });

    test('shows knockout when damage equals target HP', () {
      expect(
        damagePreviewSummary(damage: 50, targetHp: 50),
        'Estimated damage: 50 • KNOCKOUT',
      );
    });

    test('shows knockout when damage exceeds target HP', () {
      expect(
        damagePreviewSummary(damage: 65, targetHp: 50),
        'Estimated damage: 65 • KNOCKOUT',
      );
    });
  });
}
