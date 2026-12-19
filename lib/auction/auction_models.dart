import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';

enum AuctionMode { monsterDraft, pvpBonusLot, intermission, keyReauction }

enum AiBidderPersonality { aggressive, bargain, broker }

final class AuctionLot {
  const AuctionLot({
    required this.id,
    required this.startingBid,
    this.monsterDef,
    this.itemDef,
    this.aiMaxCap,
    this.isRequiredKey = false,
  });
  final String id;
  final MonsterDef? monsterDef;
  final ItemDef? itemDef;
  final int startingBid;
  final int? aiMaxCap;
  final bool isRequiredKey;
  String get displayName => monsterDef?.name ?? itemDef?.name ?? id;
  bool get isMonster => monsterDef != null;
  bool get isItem => itemDef != null;
}

final class BidderState {
  BidderState({
    required this.id,
    required this.name,
    required this.gold,
    required this.isHuman,
    required this.slotsNeeded,
    List<String>? wonLotIds,
    this.totalSpent = 0,
  }) : wonLotIds = wonLotIds ?? <String>[];
  final String id;
  final String name;
  int gold;
  final bool isHuman;
  int slotsNeeded;
  final List<String> wonLotIds;
  int totalSpent;
}

final class AuctionBidResult {
  const AuctionBidResult({
    required this.lot,
    required this.winnerId,
    required this.winningBid,
    this.wasAutoAssigned = false,
    this.wasUnsold = false,
  });
  final AuctionLot lot;
  final String? winnerId;
  final int winningBid;
  final bool wasAutoAssigned;
  final bool wasUnsold;
}

final class AuctionLogEntry {
  const AuctionLogEntry({
    required this.lotId,
    required this.bidderId,
    required this.message,
    this.bidAmount,
  });
  final String lotId;
  final String? bidderId;
  final String message;
  final int? bidAmount;
}

final class AuctionSummary {
  const AuctionSummary({
    required this.mode,
    required this.results,
    required this.logEntries,
    required this.highestBidPaid,
    required this.spentByBidder,
    required this.missedKeyIds,
    required this.wonKeyIds,
    required this.wonRuneIds,
    required this.wonConsumableIds,
  });
  final AuctionMode mode;
  final List<AuctionBidResult> results;
  final List<AuctionLogEntry> logEntries;
  final int highestBidPaid;
  final Map<String, int> spentByBidder;
  final List<String> missedKeyIds;
  final List<String> wonKeyIds;
  final List<String> wonRuneIds;
  final List<String> wonConsumableIds;
}

final class AuctionAction {
  const AuctionAction._(this.isPass, this.bidAmount);
  const AuctionAction.pass() : this._(true, null);
  const AuctionAction.bid(int amount) : this._(false, amount);
  final bool isPass;
  final int? bidAmount;
}

abstract interface class BidderController {
  AuctionAction chooseAction(AuctionEngine engine, String bidderId);
}
