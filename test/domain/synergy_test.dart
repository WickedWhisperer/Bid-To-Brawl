import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/domain/character.dart';
import 'package:bid_to_brawl/domain/roster.dart';
import 'package:bid_to_brawl/domain/synergy.dart';

Character byId(String id) => roster.firstWhere((c) => c.id == id);
List<String> names(List<Synergy> list) => [for (final s in list) s.name];

void main() {
  test('a tank and a damage dealer activate Vanguard', () {
    final team = [byId('tidebreaker'), byId('emberwolf'), byId('nightjar')];
    expect(names(activeSynergies(team)), ['Vanguard']);
  });

  test('a team with no matching pair has no synergies', () {
    // tank, tank, controller: no combo uses that pair.
    final team = [byId('tidebreaker'), byId('quarry'), byId('hexline')];
    expect(activeSynergies(team), isEmpty);
  });

  test('bonuses apply to every member without changing the originals', () {
    final team = [byId('tidebreaker'), byId('emberwolf'), byId('nightjar')];
    final boosted = applySynergies(team);
    expect(boosted[0].attack, 10); // 8 + 2
    expect(boosted[1].attack, 18); // 16 + 2
    expect(boosted[2].attack, 17); // 15 + 2
    expect(team[1].attack, 16); // original unchanged
  });

  test('several synergies stack', () {
    final team = [byId('tidebreaker'), byId('emberwolf'), byId('glasswing')];
    expect(names(activeSynergies(team)), ['Vanguard', 'Lifeline']);
    final boosted = applySynergies(team);
    expect(boosted[1].attack, 18); // 16 + 2 (Vanguard)
    expect(boosted[1].maxHp, 80); // 70 + 10 (Lifeline)
  });

  test('every synergy has a description and at least one bonus', () {
    for (final s in allSynergies) {
      expect(s.description, isNotEmpty, reason: s.name);
      expect(
        s.hp + s.attack + s.defense + s.speed,
        greaterThan(0),
        reason: s.name,
      );
    }
  });
}
