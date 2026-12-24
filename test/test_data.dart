import 'dart:io';

import 'package:bid_to_brawl/data/repositories/game_data.dart';

final class GameDataFixtures {
  const GameDataFixtures({
    required this.elements,
    required this.moves,
    required this.monsters,
    required this.items,
    required this.ladder,
  });

  final String elements;
  final String moves;
  final String monsters;
  final String items;
  final String ladder;

  factory GameDataFixtures.fromAssets() {
    String read(String name) =>
        File('assets/data/$name.json').readAsStringSync();
    return GameDataFixtures(
      elements: read('elements'),
      moves: read('moves'),
      monsters: read('monsters'),
      items: read('items'),
      ladder: read('ladder'),
    );
  }

  GameData createGameData() => GameData.fromJsonStrings(
    elements: elements,
    moves: moves,
    monsters: monsters,
    items: items,
    ladder: ladder,
  );
}

GameData loadTestGameData() =>
    GameDataFixtures.fromAssets().createGameData();
