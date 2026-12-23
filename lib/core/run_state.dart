import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:flutter/foundation.dart';

enum RunMode { ladder, localPvp }

final class RunState extends ChangeNotifier {
  RunMode mode = RunMode.ladder;
  int p1Gold = 1000;
  int p2Gold = 1000;
  final List<String> p1TeamIds = [];
  final List<String> p2TeamIds = [];
  final List<String> rivalDraftedIds = [];
  final Set<String> ownedKeyIds = {};
  final Set<String> missedKeyIds = {};
  final List<ItemDef> activeRunes = [];
  int stageIndex = 0;
  final Set<int> clearedStages = {};
  final Map<String, int> monsterCurrentHp = {};
  double permAtkBonus = 0;
  final List<String> lastAuctionLog = [];

  static const requiredKeyIds = {'ember_key', 'tide_key', 'dawn_key'};

  bool get hasAllKeys => ownedKeyIds.containsAll(requiredKeyIds);

  void applyRune(ItemDef item) {
    if (item.kind != ItemKind.rune) {
      throw ArgumentError.value(item.kind, 'item.kind', 'Expected a rune');
    }
    if (activeRunes.any((rune) => rune.id == item.id)) {
      return;
    }
    // Active runes are passed to BattleEngine and applied there exactly once.
    // permAtkBonus is reserved for permanent consumable bonuses such as War Banner.
    activeRunes.add(item);
    notifyListeners();
  }

  void applyConsumable(ItemDef item, GameData gameData) {
    if (item.kind != ItemKind.consumable) {
      throw ArgumentError.value(
        item.kind,
        'item.kind',
        'Expected a consumable',
      );
    }
    for (final monsterId in p1TeamIds) {
      final monster = gameData.monstersById[monsterId];
      if (monster == null) {
        throw StateError('Unknown monster id: $monsterId');
      }
      final currentHp = monsterCurrentHp[monsterId] ?? monster.hp;
      final restored = item.id == 'war_banner'
          ? monster.hp
          : (monster.hp * item.value).round();
      monsterCurrentHp[monsterId] = (currentHp + restored).clamp(1, monster.hp);
    }
    if (item.id == 'war_banner') {
      permAtkBonus += item.value;
    }
    notifyListeners();
  }

  void resetForNewRun() {
    mode = RunMode.ladder;
    p1Gold = 1000;
    p2Gold = 1000;
    p1TeamIds.clear();
    p2TeamIds.clear();
    rivalDraftedIds.clear();
    ownedKeyIds.clear();
    missedKeyIds.clear();
    activeRunes.clear();
    stageIndex = 0;
    clearedStages.clear();
    monsterCurrentHp.clear();
    permAtkBonus = 0;
    lastAuctionLog.clear();
    notifyListeners();
  }

  bool unlockBossIfReady() {
    if (!hasAllKeys) {
      return false;
    }
    stageIndex = 3;
    notifyListeners();
    return true;
  }

  /// Notifies listeners after a screen settles its auction changes.
  void notifyAuctionStateChanged() => notifyListeners();
}
