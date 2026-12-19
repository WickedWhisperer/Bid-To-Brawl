import 'package:bid_to_brawl/auction/auction_models.dart';

sealed class AuctionEvent {
  const AuctionEvent();
}

final class LotOpened extends AuctionEvent {
  const LotOpened(
    this.lotIndex,
    this.totalLots,
    this.lot,
    this.startingBid,
    this.activeBidderId,
  );
  final int lotIndex;
  final int totalLots;
  final int startingBid;
  final AuctionLot lot;
  final String? activeBidderId;
}

final class BidPlaced extends AuctionEvent {
  const BidPlaced(
    this.bidderId,
    this.bidderName,
    this.amount,
    this.bidderRemainingGold,
  );
  final String bidderId;
  final String bidderName;
  final int amount;
  final int bidderRemainingGold;
}

final class BidderPassed extends AuctionEvent {
  const BidderPassed(this.bidderId, this.bidderName);
  final String bidderId;
  final String bidderName;
}

final class GoingWarning extends AuctionEvent {
  const GoingWarning(this.step, this.lot, this.leadingBidderId, this.highBid);
  final int step;
  final int highBid;
  final AuctionLot lot;
  final String? leadingBidderId;
}

final class LotSold extends AuctionEvent {
  const LotSold(this.lot, this.winnerId, this.winnerName, this.winningBid);
  final AuctionLot lot;
  final String winnerId;
  final String winnerName;
  final int winningBid;
}

final class LotAutoAssigned extends AuctionEvent {
  const LotAutoAssigned(
    this.lot,
    this.winnerId,
    this.winnerName,
    this.assignedPrice,
  );
  final AuctionLot lot;
  final String winnerId;
  final String winnerName;
  final int assignedPrice;
}

final class LotUnsold extends AuctionEvent {
  const LotUnsold(this.lot);
  final AuctionLot lot;
}

final class AuctionFinished extends AuctionEvent {
  const AuctionFinished(this.summary);
  final AuctionSummary summary;
}
