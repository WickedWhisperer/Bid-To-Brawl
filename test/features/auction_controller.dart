import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/features/auction/auction_controller.dart';

void main() {
  test('two bids lead to a reveal, then the next lot', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(auctionControllerProvider.notifier);
    AuctionUiState ui() => container.read(auctionControllerProvider);

    expect(ui().phase, AuctionPhase.handoff);
    expect(ui().bidder, 0);

    controller.ready();
    expect(ui().phase, AuctionPhase.bidding);

    controller.submitBid(30); // Player 1
    expect(ui().phase, AuctionPhase.handoff);
    expect(ui().bidder, 1);

    controller.ready();
    controller.submitBid(20); // Player 2
    expect(ui().phase, AuctionPhase.reveal);
    expect(ui().auction.lastResult!.winner, 0);

    controller.nextLot();
    expect(ui().phase, AuctionPhase.handoff);
    expect(ui().auction.lotIndex, 1);
  });

  test('playing every lot ends in the finished phase', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(auctionControllerProvider.notifier);
    AuctionUiState ui() => container.read(auctionControllerProvider);

    var guard = 0; // stops the loop if we ever get stuck
    while (ui().phase != AuctionPhase.finished && guard++ < 100) {
      switch (ui().phase) {
        case AuctionPhase.handoff:
          controller.ready();
        case AuctionPhase.bidding:
          controller.submitBid(1);
        case AuctionPhase.reveal:
          controller.nextLot();
        case AuctionPhase.finished:
          break;
      }
    }

    expect(ui().phase, AuctionPhase.finished);
    expect(ui().auction.teams[0].length, 3);
    expect(ui().auction.teams[1].length, 3);
  });
}
