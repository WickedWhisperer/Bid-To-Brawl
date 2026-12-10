import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/domain/battle.dart';
import 'package:bid_to_brawl/domain/character.dart';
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

  group('fighterStatusEffectLabels', () {
    const character = Character(
      id: 'test',
      name: 'Test Fighter',
      role: Role.controller,
      maxHp: 100,
      attack: 20,
      defense: 5,
      speed: 10,
      baseValue: 100,
    );

    test('shows the remaining stun duration as the next scheduled turn', () {
      final fighter = Fighter(character: character, hp: 80, stunned: true);
      expect(fighterStatusEffectLabels(fighter), ['STUN · NEXT TURN']);
    });

    test('shows guard duration through the current round', () {
      final fighter = Fighter(character: character, hp: 80, guarded: true);
      expect(fighterStatusEffectLabels(fighter), ['GUARD · THIS ROUND']);
    });

    test('shows ability cooldown separately from active effects', () {
      final fighter = Fighter(character: character, hp: 80, cooldown: 2);
      expect(fighterStatusEffectLabels(fighter), ['ABILITY · 2T COOLDOWN']);
    });

    test('returns no labels when the fighter has no active effects', () {
      final fighter = Fighter(character: character, hp: 100);
      expect(fighterStatusEffectLabels(fighter), isEmpty);
    });

    test('shows all simultaneous statuses', () {
      final fighter = Fighter(
        character: character,
        hp: 80,
        stunned: true,
        guarded: true,
        cooldown: 1,
      );
      expect(fighterStatusEffectLabels(fighter), [
        'STUN · NEXT TURN',
        'GUARD · THIS ROUND',
        'ABILITY · 1T COOLDOWN',
      ]);
    });
  });

}
