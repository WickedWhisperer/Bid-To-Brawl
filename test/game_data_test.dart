import 'dart:convert';

import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_data.dart';

void main() {
  late GameDataFixtures fixtures;

  setUpAll(() => fixtures = GameDataFixtures.fromAssets());


  test('bundled definitions load with all references resolved', () {
    final data = fixtures.createGameData();

    expect(data.monstersById, isNotEmpty);
    expect(data.movesById, isNotEmpty);
    expect(data.stages, isNotEmpty);
  });

  test('duplicate definition IDs are rejected', () {
    final values = jsonDecode(fixtures.monsters) as List<dynamic>;
    values.add(values.first);

    expect(
      () => GameData.fromJsonStrings(
        elements: fixtures.elements,
        moves: fixtures.moves,
        monsters: jsonEncode(values),
        items: fixtures.items,
        ladder: fixtures.ladder,
      ),
      throwsFormatException,
    );
  });

  test('non-positive monster stats are rejected during load', () {
    final values = jsonDecode(fixtures.monsters) as List<dynamic>;
    final first = Map<String, dynamic>.from(values.first as Map);
    first['hp'] = 0;
    values[0] = first;

    expect(
      () => GameData.fromJsonStrings(
        elements: fixtures.elements,
        moves: fixtures.moves,
        monsters: jsonEncode(values),
        items: fixtures.items,
        ladder: fixtures.ladder,
      ),
      throwsFormatException,
    );
  });

  test('invalid status probabilities are rejected during load', () {
    final values = jsonDecode(fixtures.moves) as List<dynamic>;
    final first = Map<String, dynamic>.from(values.first as Map);
    first['statusChance'] = 1.5;
    values[0] = first;

    expect(
      () => GameData.fromJsonStrings(
        elements: fixtures.elements,
        moves: jsonEncode(values),
        monsters: fixtures.monsters,
        items: fixtures.items,
        ladder: fixtures.ladder,
      ),
      throwsFormatException,
    );
  });

  test('consumables must declare an explicit effect', () {
    final values = jsonDecode(fixtures.items) as List<dynamic>;
    final tonic = values.firstWhere(
      (value) => (value as Map<String, dynamic>)['id'] == 'heal_tonic',
    ) as Map<String, dynamic>;
    tonic.remove('effect');

    expect(
      () => GameData.fromJsonStrings(
        elements: fixtures.elements,
        moves: fixtures.moves,
        monsters: fixtures.monsters,
        items: jsonEncode(values),
        ladder: fixtures.ladder,
      ),
      throwsFormatException,
    );
  });

  test('missing move references are rejected during load', () {
    final values = jsonDecode(fixtures.monsters) as List<dynamic>;
    final first = Map<String, dynamic>.from(values.first as Map);
    first['moveIds'] = ['missing_move'];
    values[0] = first;

    expect(
      () => GameData.fromJsonStrings(
        elements: fixtures.elements,
        moves: fixtures.moves,
        monsters: jsonEncode(values),
        items: fixtures.items,
        ladder: fixtures.ladder,
      ),
      throwsFormatException,
    );
  });
}
