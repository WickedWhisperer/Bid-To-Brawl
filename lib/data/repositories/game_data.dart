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

    final movesById = _indexById(moveDefs, (move) => move.id, 'move');
    final monstersById = _indexById(
      monsterDefs,
      (monster) => monster.id,
      'monster',
    );
    final itemsById = _indexById(itemDefs, (item) => item.id, 'item');
    _validateReferences(
      chart: chart,
      movesById: movesById,
      monstersById: monstersById,
      itemsById: itemsById,
      stages: stages,
    );

    return GameData._(
      elementChart: Map.unmodifiable(chart),
      movesById: Map.unmodifiable(movesById),
      monstersById: Map.unmodifiable(monstersById),
      playableMonsters: List.unmodifiable(
        monsterDefs.where((monster) => monster.isPlayable),
      ),
      itemsById: Map.unmodifiable(itemsById),
      stages: List.unmodifiable(stages),
    );
  }

  static Map<String, T> _indexById<T>(
    List<T> values,
    String Function(T) idOf,
    String kind,
  ) {
    final indexed = <String, T>{};
    for (final value in values) {
      final id = idOf(value);
      if (indexed.containsKey(id)) {
        throw FormatException('Duplicate $kind id "$id" in game data.');
      }
      indexed[id] = value;
    }
    return indexed;
  }

  static void _validateReferences({
    required Map<ElementType, Map<ElementType, double>> chart,
    required Map<String, MoveDef> movesById,
    required Map<String, MonsterDef> monstersById,
    required Map<String, ItemDef> itemsById,
    required List<StageDef> stages,
  }) {
    final playable = monstersById.values
        .where((monster) => monster.isPlayable)
        .toList();
    final bosses = monstersById.values
        .where((monster) => monster.isBoss)
        .toList();
    if (playable.length != 6) {
      throw FormatException(
        'Expected exactly six playable monsters; found ${playable.length}.',
      );
    }
    if (bosses.length != 1 || bosses.single.isPlayable) {
      throw const FormatException(
        'Expected exactly one non-playable final boss.',
      );
    }

    for (final monster in monstersById.values) {
      if (monster.hp <= 0 ||
          monster.atk <= 0 ||
          monster.spd <= 0 ||
          monster.stam <= 0) {
        throw FormatException(
          'Monster "${monster.id}" has non-positive base stats.',
        );
      }
      if (monster.moveIds.toSet().length != monster.moveIds.length) {
        throw FormatException(
          'Monster "${monster.id}" contains duplicate move IDs.',
        );
      }
    }

    for (final move in movesById.values) {
      if (move.powerMult < 0 ||
          move.staminaCost < 0 ||
          move.cooldown < 0 ||
          move.statusChance < 0 ||
          move.statusChance > 1 ||
          move.statusDuration < 0 ||
          move.healPercent < 0 ||
          move.shieldPercent < 0 ||
          move.staminaRestore < 0) {
        throw FormatException(
          'Move "${move.id}" contains an invalid combat value.',
        );
      }
    }

    for (final item in itemsById.values) {
      if (item.startBid < 0 ||
          item.aiMaxCap < item.startBid ||
          item.value < 0) {
        throw FormatException(
          'Item "${item.id}" contains an invalid auction value.',
        );
      }
      final isConsumable = item.kind == ItemKind.consumable;
      final hasConsumableEffect = item.effect != ConsumableEffect.none;
      if (isConsumable != hasConsumableEffect) {
        throw FormatException(
          'Item "${item.id}" has an invalid consumable effect definition.',
        );
      }
    }

    for (final attacker in ElementType.values) {
      final defenders = chart[attacker];
      if (defenders == null) {
        throw FormatException('Missing element chart row "${attacker.name}".');
      }
      for (final defender in ElementType.values) {
        if (!defenders.containsKey(defender)) {
          throw FormatException(
            'Missing element matchup ${attacker.name} vs ${defender.name}.',
          );
        }
      }
    }

    for (final monster in monstersById.values) {
      for (final moveId in [...monster.moveIds, monster.specialMoveId]) {
        if (!movesById.containsKey(moveId)) {
          throw FormatException(
            'Monster "${monster.id}" references missing move "$moveId".',
          );
        }
      }
    }

    if (stages.length != 4) {
      throw FormatException(
        'Expected four ladder stages; found ${stages.length}.',
      );
    }
    var bossStageCount = 0;
    for (var i = 0; i < stages.length; i++) {
      final stage = stages[i];
      if (stage.isBossStage) {
        bossStageCount++;
        if (i != stages.length - 1) {
          throw const FormatException(
            'The boss stage must be the final ladder stage.',
          );
        }
      }
      if (stage.index != i) {
        throw FormatException(
          'Expected ladder stage index $i; found ${stage.index}.',
        );
      }
      for (final monsterId in stage.enemyMonsterIds) {
        if (!monstersById.containsKey(monsterId)) {
          throw FormatException(
            'Stage "${stage.name}" references missing monster "$monsterId".',
          );
        }
      }
      final keyId = stage.intermissionKeyId;
      if (keyId != null && !itemsById.containsKey(keyId)) {
        throw FormatException(
          'Stage "${stage.name}" references missing key item "$keyId".',
        );
      }
    }
    if (bossStageCount != 1) {
      throw FormatException(
        'Expected exactly one final boss stage; found $bossStageCount.',
      );
    }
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

  MoveDef getSpecialMoveForMonster(MonsterDef monster) =>
      _required(movesById, monster.specialMoveId, 'special move');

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
