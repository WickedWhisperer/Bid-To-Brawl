import 'dart:convert';

import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/models/stage_def.dart';
import 'package:flutter/services.dart';

/// Immutable, parsed game definitions loaded from the bundled JSON assets.
final class GameData {
  GameData._({
    required this.elementChart,
    required this.movesById,
    required this.monstersById,
    required this.playableMonsters,
    required this.itemsById,
    required this.stages,
  });

  final Map<ElementType, Map<ElementType, double>> elementChart;
  final Map<String, MoveDef> movesById;
  final Map<String, MonsterDef> monstersById;
  final List<MonsterDef> playableMonsters;
  final Map<String, ItemDef> itemsById;
  final List<StageDef> stages;

  static Future<GameData> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final contents = await Future.wait([
      assets.loadString('assets/data/elements.json'),
      assets.loadString('assets/data/moves.json'),
      assets.loadString('assets/data/monsters.json'),
      assets.loadString('assets/data/items.json'),
      assets.loadString('assets/data/ladder.json'),
    ]);

    return GameData.fromJsonStrings(
      elements: contents[0],
      moves: contents[1],
      monsters: contents[2],
      items: contents[3],
      ladder: contents[4],
    );
  }

  /// Parses the same asset documents from disk or another pure-Dart source.
  /// This keeps combat tests independent of Flutter asset bindings.
  factory GameData.fromJsonStrings({
    required String elements,
    required String moves,
    required String monsters,
    required String items,
    required String ladder,
  }) {
    final rawChart = jsonDecode(elements) as Map<String, dynamic>;
    final chart = <ElementType, Map<ElementType, double>>{};
    for (final row in rawChart.entries) {
      final attacker = ElementType.fromJson(row.key);
      final defenders = row.value as Map<String, dynamic>;
      chart[attacker] = Map.unmodifiable({
        for (final entry in defenders.entries)
          ElementType.fromJson(entry.key): (entry.value as num).toDouble(),
      });
    }

    final moveDefs = _decodeList(moves, MoveDef.fromJson);
    final monsterDefs = _decodeList(monsters, MonsterDef.fromJson);
    final itemDefs = _decodeList(items, ItemDef.fromJson);
    final stages = _decodeList(ladder, StageDef.fromJson)
      ..sort((a, b) => a.index.compareTo(b.index));

    return GameData._(
      elementChart: Map.unmodifiable(chart),
      movesById: Map.unmodifiable({for (final move in moveDefs) move.id: move}),
      monstersById: Map.unmodifiable({
        for (final monster in monsterDefs) monster.id: monster,
      }),
      playableMonsters: List.unmodifiable(
        monsterDefs.where((monster) => monster.isPlayable),
      ),
      itemsById: Map.unmodifiable({for (final item in itemDefs) item.id: item}),
      stages: List.unmodifiable(stages),
    );
  }

  static List<T> _decodeList<T>(
    String source,
    T Function(Map<String, dynamic>) parse,
  ) {
    final values = jsonDecode(source) as List<dynamic>;
    return values
        .map((value) => parse(Map<String, dynamic>.from(value as Map)))
        .toList();
  }

  List<MoveDef> getMovesForMonster(MonsterDef monster) => List.unmodifiable(
    monster.moveIds.map((id) => _required(movesById, id, 'move')),
  );

  double getElementMultiplier(ElementType attacker, ElementType defender) =>
      elementChart[attacker]?[defender] ??
      (throw StateError(
        'No element multiplier for ${attacker.name} vs ${defender.name}',
      ));

  StageDef getStage(int index) => stages.firstWhere(
    (stage) => stage.index == index,
    orElse: () => throw RangeError.index(
      index,
      stages,
      'index',
      'No stage exists at this index',
    ),
  );

  ItemDef getItem(String id) => _required(itemsById, id, 'item');

  static T _required<T>(Map<String, T> values, String id, String kind) =>
      values[id] ?? (throw StateError('Unknown $kind id: $id'));
}
