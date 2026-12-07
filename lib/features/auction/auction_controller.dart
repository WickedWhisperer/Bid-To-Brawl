import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/auction.dart';
import '../../domain/roster.dart';

/// Which screen of the pass-the-phone flow we're in.
enum AuctionPhase { handoff, bidding, reveal, finished }

/// Everything the screen needs to draw itself.
class AuctionUiState {
  const AuctionUiState({
    required this.auction,
    required this.phase,
    required this.bidder,
    required this.bids,
  });

  final AuctionState auction;
  final AuctionPhase phase;

  /// Whose turn it is to bid (0 or 1).
  final int bidder;

  /// Bids collected so far for the current lot.
  final List<int> bids;

  AuctionUiState copyWith({
    AuctionState? auction,
    AuctionPhase? phase,
    int? bidder,
    List<int>? bids,
  }) {
    return AuctionUiState(
      auction: auction ?? this.auction,
      phase: phase ?? this.phase,
      bidder: bidder ?? this.bidder,
      bids: bids ?? this.bids,
    );
  }
}

class AuctionController extends Notifier<AuctionUiState> {
  /// Riverpod calls this once to create the starting state.
  @override
  AuctionUiState build() => _freshGame();

  AuctionUiState _freshGame() => AuctionUiState(
    auction: AuctionState.start(
      pool: roster,
      seed: DateTime.now().millisecondsSinceEpoch,
    ),
    phase: AuctionPhase.handoff,
    bidder: 0,
    bids: const [0, 0],
  );

  void newGame() => state = _freshGame();

  /// The current bidder has the phone and is ready.
  void ready() => state = state.copyWith(phase: AuctionPhase.bidding);

  /// The current bidder locks in [amount].
  void submitBid(int amount) {
    final bids = List<int>.of(state.bids)..[state.bidder] = amount;
    final next = state.bidder + 1;

    // Player 2 still has to bid (and is allowed to).
    if (next < 2 && state.auction.canBid(next)) {
      state = state.copyWith(
        bids: bids,
        bidder: next,
        phase: AuctionPhase.handoff,
      );
      return;
    }

    // Everyone who can bid has bid: sell the lot.
    state = state.copyWith(
      auction: state.auction.resolve(bids),
      bids: const [0, 0],
      phase: AuctionPhase.reveal,
    );
  }

  /// Move on after the reveal.
  void nextLot() {
    final auction = state.auction;
    if (auction.isFinished) {
      state = state.copyWith(phase: AuctionPhase.finished);
      return;
    }
    state = state.copyWith(
      bids: const [0, 0],
      bidder: auction.canBid(0) ? 0 : 1,
      phase: AuctionPhase.handoff,
    );
  }
}

final auctionControllerProvider =
    NotifierProvider<AuctionController, AuctionUiState>(AuctionController.new);
