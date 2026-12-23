import 'dart:convert';
import 'dart:io';

import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late String elements;
  late String moves;
  late String monsters;
  late String items;
  late String ladder;

  setUpAll(() {
    elements = File('assets/data/elements.json').readAsStringSync();
    moves = File('assets/data/moves.json').readAsStringSync();
    monsters = File('assets/data/monsters.json').readAsStringSync();
    items = File('assets/data/items.json').readAsStringSync();
    ladder = File('assets/data/ladder.json').readAsStringSync();
  });

  test('bundled definitions load with all references resolved', () {
    final data = GameData.fromJsonStrings(
      elements: elements,
      moves: moves,
      monsters: monsters,
      items: items,
      ladder: ladder,
    );

    expect(data.monstersById, isNotEmpty);
    expect(data.movesById, isNotEmpty);
    expect(data.stages, isNotEmpty);
  });

  test('duplicate definition IDs are rejected', () {
    final values = jsonDecode(monsters) as List<dynamic>;
    values.add(values.first);

    expect(
      () => GameData.fromJsonStrings(
        elements: elements,
        moves: moves,
        monsters: jsonEncode(values),
        items: items,
        ladder: ladder,
      ),
      throwsFormatException,
    );
  });

  test('non-positive monster stats are rejected during load', () {
    final values = jsonDecode(monsters) as List<dynamic>;
    final first = Map<String, dynamic>.from(values.first as Map);
    first['hp'] = 0;
    values[0] = first;

    expect(
      () => GameData.fromJsonStrings(
        elements: elements,
        moves: moves,
        monsters: jsonEncode(values),
        items: items,
        ladder: ladder,
      ),
      throwsFormatException,
    );
  });

  test('invalid status probabilities are rejected during load', () {
    final values = jsonDecode(moves) as List<dynamic>;
    final first = Map<String, dynamic>.from(values.first as Map);
    first['statusChance'] = 1.5;
    values[0] = first;

    expect(
      () => GameData.fromJsonStrings(
        elements: elements,
        moves: jsonEncode(values),
        monsters: monsters,
        items: items,
        ladder: ladder,
      ),
      throwsFormatException,
    );
  });

  test('missing move references are rejected during load', () {
    final values = jsonDecode(monsters) as List<dynamic>;
    final first = Map<String, dynamic>.from(values.first as Map);
    first['moveIds'] = ['missing_move'];
    values[0] = first;

    expect(
      () => GameData.fromJsonStrings(
        elements: elements,
        moves: moves,
        monsters: jsonEncode(values),
        items: items,
        ladder: ladder,
      ),
      throwsFormatException,
    );
  });
}
