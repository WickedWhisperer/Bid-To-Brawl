import 'dart:math';

import 'package:bid_to_brawl/auction/auction_event.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';

final class AuctionEngine {
  AuctionEngine._(this.mode, this.lots, this.bidders, this.random);
  static const incrementSteps = <int>[25, 50, 100];
  static const reservePerSlot = 50;
  static const draftStartingGold = 1000;
  final AuctionMode mode;
  final List<AuctionLot> lots;
  final List<BidderState> bidders;
  final Random random;
  final List<AuctionBidResult> results = [];
  final List<AuctionLogEntry> logEntries = [];
  int currentLotIndex = -1;
  int currentHighBid = 0;
  String? currentHighBidderId;
  String? activeBidderId;
  bool isFinished = false;
  bool _started = false;
  int _unclaimedPasses = 0;
  AuctionLot? get currentLot =>
      currentLotIndex >= 0 && currentLotIndex < lots.length
      ? lots[currentLotIndex]
      : null;
  int get remainingMonsterLots => mode == AuctionMode.monsterDraft
      ? lots.length - (currentLotIndex < 0 ? 0 : currentLotIndex)
      : 0;
  BidderState bidder(String id) => bidders.firstWhere((b) => b.id == id);

  factory AuctionEngine.forMonsterDraft({
    required List<MonsterDef> playableMonsters,
    required bool isLocalPvp,
    String p1Name = 'You',
    String p2Name = 'Rival',
    int startingGold = 1000,
    Random? random,
  }) {
    final rng = random ?? Random();
    final monsters = playableMonsters.where((m) => m.isPlayable).toList()
      ..shuffle(rng);
    if (monsters.length < 6) {
      throw ArgumentError('Monster draft requires six playable monsters.');
    }
    return AuctionEngine._(
      AuctionMode.monsterDraft,
      monsters
          .take(6)
          .map((m) => AuctionLot(id: m.id, monsterDef: m, startingBid: 100))
          .toList(),
      [
        BidderState(
          id: 'p1',
          name: p1Name,
          gold: startingGold,
          isHuman: true,
          slotsNeeded: 3,
        ),
        BidderState(
          id: 'p2',
          name: p2Name,
          gold: startingGold,
          isHuman: isLocalPvp,
          slotsNeeded: 3,
        ),
      ],
      rng,
    );
  }
  factory AuctionEngine.forPvpBonusLot({
    required List<ItemDef> allItems,
    required int p1Gold,
    required int p2Gold,
    String p1Name = 'Player 1',
    String p2Name = 'Player 2',
    Random? random,
  }) {
    final rng = random ?? Random();
    final runes = allItems.where((i) => i.kind == ItemKind.rune).toList();
    if (runes.isEmpty) {
      throw ArgumentError('At least one rune is required.');
    }
    final item = runes[rng.nextInt(runes.length)];
    return AuctionEngine._(
      AuctionMode.pvpBonusLot,
      [
        AuctionLot(
          id: item.id,
          itemDef: item,
          startingBid: item.startBid,
          aiMaxCap: item.aiMaxCap,
        ),
      ],
      [
        BidderState(
          id: 'p1',
          name: p1Name,
          gold: p1Gold,
          isHuman: true,
          slotsNeeded: 0,
        ),
        BidderState(
          id: 'p2',
          name: p2Name,
          gold: p2Gold,
          isHuman: true,
          slotsNeeded: 0,
        ),
      ],
      rng,
    );
  }
  factory AuctionEngine.forIntermission({
    required List<ItemDef> allItems,
    required String keyId,
    required int playerGold,
    required List<String> ownedRuneIds,
    int brokerGold = 9999,
    String playerName = 'You',
    Random? random,
  }) {
    final rng = random ?? Random();
    final key = allItems.firstWhere(
      (i) => i.id == keyId && i.kind == ItemKind.sanctumKey,
    );
    final runes = allItems.where((i) => i.kind == ItemKind.rune).toList();
    if (runes.isEmpty) {
      throw ArgumentError('At least one rune is required.');
    }
    final available = runes.where((i) => !ownedRuneIds.contains(i.id)).toList();
    final rune =
        (available.isEmpty ? runes : available)[rng.nextInt(
          (available.isEmpty ? runes : available).length,
        )];
    final consumables = allItems
        .where((i) => i.kind == ItemKind.consumable)
        .toList();
    if (consumables.isEmpty) {
      throw ArgumentError('At least one consumable is required.');
    }
    final consumable = consumables[rng.nextInt(consumables.length)];
    return AuctionEngine._(
      AuctionMode.intermission,
      [key, rune, consumable]
          .map(
            (i) => AuctionLot(
              id: i.id,
              itemDef: i,
              startingBid: i.startBid,
              aiMaxCap: i.aiMaxCap,
              isRequiredKey: i.kind == ItemKind.sanctumKey,
            ),
          )
          .toList(),
      [
        BidderState(
          id: 'p1',
          name: playerName,
          gold: playerGold,
          isHuman: true,
          slotsNeeded: 0,
        ),
        BidderState(
          id: 'p2',
          name: 'The Broker',
          gold: brokerGold,
          isHuman: false,
          slotsNeeded: 0,
        ),
      ],
      rng,
    );
  }
  factory AuctionEngine.forKeyReauction({
    required ItemDef keyItem,
    required int playerGold,
    int brokerGold = 9999,
    String playerName = 'You',
    Random? random,
  }) => AuctionEngine._(
    AuctionMode.keyReauction,
    [
      AuctionLot(
        id: keyItem.id,
        itemDef: keyItem,
        startingBid: keyItem.startBid,
        aiMaxCap: keyItem.aiMaxCap,
        isRequiredKey: true,
      ),
    ],
    [
      BidderState(
        id: 'p1',
        name: playerName,
        gold: playerGold,
        isHuman: true,
        slotsNeeded: 0,
      ),
      BidderState(
        id: 'p2',
        name: 'The Broker',
        gold: brokerGold,
        isHuman: false,
        slotsNeeded: 0,
      ),
    ],
    random ?? Random(),
  );

  int maxAllowedBid(String id) {
    final b = bidder(id);
    if (mode == AuctionMode.monsterDraft) {
      return b.slotsNeeded <= 0
          ? 0
          : max(0, b.gold - (b.slotsNeeded - 1) * reservePerSlot);
    }
    return b.gold;
  }

  List<int> validBidAmounts(String id) {
    final lot = currentLot;
    if (lot == null || isFinished || id != activeBidderId) {
      return [];
    }
    final cap = maxAllowedBid(id);
    if (currentHighBidderId == null) {
      return lot.startingBid <= cap ? [lot.startingBid] : [];
    }
    return incrementSteps
        .map((x) => currentHighBid + x)
        .where((x) => x <= cap)
        .toList();
  }

  bool canBid(String id, int amount) =>
      !isFinished &&
      id == activeBidderId &&
      validBidAmounts(id).contains(amount) &&
      amount <= maxAllowedBid(id);
  List<AuctionEvent> startAuction() {
    if (_started) {
      return [];
    }
    _started = true;
    return _openNext();
  }

  List<AuctionEvent> placeBid(String id, int amount) {
    if (!canBid(id, amount)) {
      throw ArgumentError('Illegal bid $amount by $id.');
    }
    final b = bidder(id);
    final lot = currentLot!;
    currentHighBid = amount;
    currentHighBidderId = id;
    _unclaimedPasses = 0;
    logEntries.add(
      AuctionLogEntry(
        lotId: lot.id,
        bidderId: id,
        message: '${b.name} bids $amount',
        bidAmount: amount,
      ),
    );
    final events = <AuctionEvent>[BidPlaced(id, b.name, amount, b.gold)];
    activeBidderId = _other(id).id;
    if (validBidAmounts(activeBidderId!).isEmpty) {
      final other = bidder(activeBidderId!);
      events.add(BidderPassed(other.id, other.name));
      logEntries.add(
        AuctionLogEntry(
          lotId: lot.id,
          bidderId: other.id,
          message: '${other.name} cannot raise',
        ),
      );
      events.addAll(_sell());
    }
    return events;
  }

  List<AuctionEvent> pass(String id) {
    if (isFinished || id != activeBidderId) {
      throw ArgumentError("It is not $id's turn.");
    }
    final lot = currentLot!;
    final b = bidder(id);
    final events = <AuctionEvent>[BidderPassed(id, b.name)];
    logEntries.add(
      AuctionLogEntry(lotId: lot.id, bidderId: id, message: '${b.name} passes'),
    );
    if (currentHighBidderId != null) {
      events.addAll(_sell());
      return events;
    }
    _unclaimedPasses++;
    final other = _other(id);
    if (_unclaimedPasses == 1 &&
        other.gold >= lot.startingBid &&
        (mode != AuctionMode.monsterDraft || other.slotsNeeded > 0)) {
      activeBidderId = other.id;
      return events;
    }
    if (mode == AuctionMode.monsterDraft) {
      final eligible = bidders.where((x) => x.slotsNeeded > 0).toList()
        ..sort((a, c) => c.slotsNeeded.compareTo(a.slotsNeeded));
      final winner = eligible.isEmpty ? null : eligible.first;
      if (winner != null) {
        events.addAll(_assign(winner, min(50, winner.gold)));
      } else {
        events.addAll(_unsold());
      }
    } else {
      events.addAll(_unsold());
    }
    return events;
  }

  List<AuctionEvent> handleTimeout() =>
      isFinished || activeBidderId == null ? [] : pass(activeBidderId!);
  BidderState _other(String id) => bidders.firstWhere((x) => x.id != id);
  List<AuctionEvent> _sell() {
    final lot = currentLot!;
    final id = currentHighBidderId!;
    final w = bidder(id);
    final events = <AuctionEvent>[
      GoingWarning(1, lot, id, currentHighBid),
      GoingWarning(2, lot, id, currentHighBid),
      LotSold(lot, id, w.name, currentHighBid),
    ];
    _settle(w, lot, currentHighBid);
    results.add(
      AuctionBidResult(lot: lot, winnerId: id, winningBid: currentHighBid),
    );
    return [...events, ..._openNext()];
  }

  List<AuctionEvent> _assign(BidderState w, int price) {
    final lot = currentLot!;
    _settle(w, lot, price);
    results.add(
      AuctionBidResult(
        lot: lot,
        winnerId: w.id,
        winningBid: price,
        wasAutoAssigned: true,
      ),
    );
    return [LotAutoAssigned(lot, w.id, w.name, price), ..._openNext()];
  }

  void _settle(BidderState w, AuctionLot lot, int price) {
    w.gold -= price;
    w.totalSpent += price;
    w.wonLotIds.add(lot.id);
    if (w.slotsNeeded > 0) {
      w.slotsNeeded--;
    }
    logEntries.add(
      AuctionLogEntry(
        lotId: lot.id,
        bidderId: w.id,
        message: '${w.name} wins ${lot.displayName} for $price',
        bidAmount: price,
      ),
    );
  }

  List<AuctionEvent> _unsold() {
    final lot = currentLot!;
    results.add(
      AuctionBidResult(
        lot: lot,
        winnerId: null,
        winningBid: 0,
        wasUnsold: true,
      ),
    );
    logEntries.add(
      AuctionLogEntry(
        lotId: lot.id,
        bidderId: null,
        message: '${lot.displayName} unsold',
      ),
    );
    return [LotUnsold(lot), ..._openNext()];
  }

  List<AuctionEvent> _openNext() {
    final events = <AuctionEvent>[];
    currentLotIndex++;
    currentHighBid = 0;
    currentHighBidderId = null;
    _unclaimedPasses = 0;
    while (currentLotIndex < lots.length) {
      final lot = lots[currentLotIndex];
      if (mode == AuctionMode.monsterDraft) {
        final remaining = lots.length - currentLotIndex;
        final need = bidders.where((b) => b.slotsNeeded > 0).toList();
        if (need.isEmpty) {
          currentLotIndex = lots.length;
          break;
        }
        final forced = need
            .where(
              (b) => b.slotsNeeded == remaining || b.gold < lot.startingBid,
            )
            .toList();
        if (need.length == 1 || forced.isNotEmpty) {
          final winner = (forced.isEmpty ? need : forced).reduce(
            (a, b) =>
                a.slotsNeeded > b.slotsNeeded ||
                    a.slotsNeeded == b.slotsNeeded && a.gold > b.gold
                ? a
                : b,
          );
          final price = min(50, winner.gold);
          _settle(winner, lot, price);
          results.add(
            AuctionBidResult(
              lot: lot,
              winnerId: winner.id,
              winningBid: price,
              wasAutoAssigned: true,
            ),
          );
          events.add(LotAutoAssigned(lot, winner.id, winner.name, price));
          currentLotIndex++;
          continue;
        }
      }
      activeBidderId = bidders.first.id;
      events.add(
        LotOpened(
          currentLotIndex,
          lots.length,
          lot,
          lot.startingBid,
          activeBidderId,
        ),
      );
      return events;
    }
    activeBidderId = null;
    isFinished = true;
    events.add(AuctionFinished(summary));
    return events;
  }

  AuctionSummary get summary {
    final missed = <String>[];
    final wonKeys = <String>[];
    final runes = <String>[];
    final cons = <String>[];
    for (final r in results) {
      if (r.lot.isRequiredKey) {
        if (r.winnerId == 'p1') {
          wonKeys.add(r.lot.id);
        } else {
          missed.add(r.lot.id);
        }
      }
      if (r.winnerId == 'p1' && r.lot.itemDef?.kind == ItemKind.rune) {
        runes.add(r.lot.id);
      }
      if (r.winnerId == 'p1' && r.lot.itemDef?.kind == ItemKind.consumable) {
        cons.add(r.lot.id);
      }
    }
    return AuctionSummary(
      mode: mode,
      results: List.unmodifiable(results),
      logEntries: List.unmodifiable(logEntries),
      highestBidPaid: results
          .where((r) => r.winnerId == 'p1')
          .fold(0, (v, r) => max(v, r.winningBid)),
      spentByBidder: Map.unmodifiable({
        for (final b in bidders) b.id: b.totalSpent,
      }),
      missedKeyIds: List.unmodifiable(missed),
      wonKeyIds: List.unmodifiable(wonKeys),
      wonRuneIds: List.unmodifiable(runes),
      wonConsumableIds: List.unmodifiable(cons),
    );
  }
}
