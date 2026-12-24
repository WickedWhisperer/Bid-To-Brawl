import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';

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
