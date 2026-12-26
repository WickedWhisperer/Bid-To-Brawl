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

  void completeMonsterDraft({
    required List<String> playerMonsterIds,
    required List<String> rivalMonsterIds,
    required int playerGold,
    required int rivalGold,
    required bool isLocalPvp,
    required List<String> auctionLog,
  }) {
    if (playerMonsterIds.length != 3 || rivalMonsterIds.length != 3) {
      throw ArgumentError(
        'A monster draft must assign three monsters per team.',
      );
    }
    mode = isLocalPvp ? RunMode.localPvp : RunMode.ladder;
    p1Gold = playerGold;
    p2Gold = rivalGold;
    p1TeamIds
      ..clear()
      ..addAll(playerMonsterIds);
    p2TeamIds
      ..clear()
      ..addAll(rivalMonsterIds);
    rivalDraftedIds
      ..clear()
      ..addAll(isLocalPvp ? const <String>[] : rivalMonsterIds);
    monsterCurrentHp.clear();
    _replaceAuctionLog(auctionLog);
    notifyListeners();
  }

  void settleIntermission({
    required int playerGold,
    required Iterable<String> wonKeyIds,
    required Iterable<String> missedKeyIds,
    required Iterable<String> wonRuneIds,
    required Iterable<String> wonConsumableIds,
    required GameData gameData,
    required List<String> auctionLog,
  }) {
    p1Gold = playerGold;
    for (final id in wonKeyIds) {
      ownedKeyIds.add(id);
      this.missedKeyIds.remove(id);
    }
    this.missedKeyIds.addAll(missedKeyIds);
    for (final id in wonRuneIds) {
      _addRune(gameData.getItem(id));
    }
    for (final id in wonConsumableIds) {
      _applyConsumable(gameData.getItem(id), gameData);
    }
    _replaceAuctionLog(auctionLog);
    notifyListeners();
  }

  void settleKeyReauction({
    required int playerGold,
    required Iterable<String> wonKeyIds,
    required Iterable<String> missedKeyIds,
    required List<String> auctionLog,
  }) {
    p1Gold = playerGold;
    for (final id in wonKeyIds) {
      ownedKeyIds.add(id);
      this.missedKeyIds.remove(id);
    }
    this.missedKeyIds.addAll(missedKeyIds);
    _replaceAuctionLog(auctionLog);
    notifyListeners();
  }

  void recordBattleResult({
    required Map<String, int> currentHpByMonsterId,
    int goldEarned = 0,
    int? clearedStageIndex,
    bool isBossStage = false,
  }) {
    if (goldEarned < 0) {
      throw ArgumentError.value(
        goldEarned,
        'goldEarned',
        'Must not be negative',
      );
    }
    monsterCurrentHp.addAll(currentHpByMonsterId);
    p1Gold += goldEarned;

    if (clearedStageIndex != null) {
      clearedStages.add(clearedStageIndex);
      if (isBossStage) {
        if (hasAllKeys) {
          stageIndex = 3;
        }
      } else if (stageIndex <= clearedStageIndex) {
        stageIndex = (clearedStageIndex + 1).clamp(0, 3);
      }
    }
    notifyListeners();
  }

  void applyRune(ItemDef item) {
    if (_addRune(item)) {
      notifyListeners();
    }
  }

  bool _addRune(ItemDef item) {
    if (item.kind != ItemKind.rune) {
      throw ArgumentError.value(item.kind, 'item.kind', 'Expected a rune');
    }
    if (activeRunes.any((rune) => rune.id == item.id)) {
      return false;
    }
    activeRunes.add(item);
    return true;
  }

  void applyConsumable(ItemDef item, GameData gameData) {
    _applyConsumable(item, gameData);
    notifyListeners();
  }

  void _applyConsumable(ItemDef item, GameData gameData) {
    if (item.kind != ItemKind.consumable) {
      throw ArgumentError.value(
        item.kind,
        'item.kind',
        'Expected a consumable',
      );
    }
    if (item.effect == ConsumableEffect.none) {
      throw ArgumentError.value(
        item.effect,
        'item.effect',
        'Expected a defined consumable effect',
      );
    }

    final squad = p1TeamIds.map((id) {
      final monster = gameData.monstersById[id];
      if (monster == null) {
        throw StateError('Unknown monster id: $id');
      }
      return (id: id, monster: monster);
    }).toList();

    for (final member in squad) {
      final currentHp = monsterCurrentHp[member.id] ?? member.monster.hp;
      final restored = switch (item.effect) {
        ConsumableEffect.none => 0,
        ConsumableEffect.healPercent =>
          (member.monster.hp * item.value).round(),
        ConsumableEffect.fullHealAndAttackBoost => member.monster.hp,
      };
      monsterCurrentHp[member.id] = (currentHp + restored).clamp(
        restored > 0 ? 1 : 0,
        member.monster.hp,
      );
    }

    if (item.effect == ConsumableEffect.fullHealAndAttackBoost) {
      permAtkBonus += item.value;
    }
  }

  void _replaceAuctionLog(List<String> entries) {
    lastAuctionLog
      ..clear()
      ..addAll(entries);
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
}
