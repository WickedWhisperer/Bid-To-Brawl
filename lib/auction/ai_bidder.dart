import 'dart:math';

import 'package:bid_to_brawl/auction/auction_controller.dart';
import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';

final class AIBidder implements BidderController {
  AIBidder(this.personality, {Random? random}) : random = random ?? Random();
  final AiBidderPersonality personality;
  final Random random;
  @override
  AuctionAction chooseAction(AuctionEngine engine, String bidderId) {
    final lot = engine.currentLot;
    if (lot == null) {
      return const AuctionAction.pass();
    }
    final bidder = engine.bidder(bidderId);
    if (engine.mode == AuctionMode.monsterDraft && bidder.slotsNeeded == 0) {
      return const AuctionAction.pass();
    }
    final legal = engine.validBidAmounts(bidderId);
    if (legal.isEmpty) {
      return const AuctionAction.pass();
    }
    int valuation;
    if (lot.monsterDef case final m?) {
      final scale = switch (personality) {
        AiBidderPersonality.aggressive => 1.12,
        AiBidderPersonality.bargain => 0.88,
        AiBidderPersonality.broker => 1.0,
      };
      valuation =
          ((m.hp * 0.45 + m.atk * 1.45 + m.spd * 1.15) *
                  scale *
                  (0.9 + random.nextDouble() * 0.2))
              .round();
    } else {
      final cap = lot.aiMaxCap ?? lot.itemDef?.aiMaxCap ?? 0;
      valuation = lot.isRequiredKey
          ? cap
          : (cap * (0.95 + random.nextDouble() * 0.05)).round();
    }
    valuation = min(valuation, engine.maxAllowedBid(bidderId));
    final minBid = legal.first;
    var amount = minBid;
    if (personality == AiBidderPersonality.aggressive &&
        legal.length > 1 &&
        random.nextDouble() < 0.3) {
      amount = legal[1];
    }
    final itemCap = lot.aiMaxCap;
    if (amount > engine.maxAllowedBid(bidderId) ||
        amount > valuation ||
        (lot.itemDef != null && itemCap != null && amount > itemCap)) {
      return const AuctionAction.pass();
    }
    return AuctionAction.bid(amount);
  }
}
