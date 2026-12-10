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
  void ready() {
    if (state.phase != AuctionPhase.handoff) {
      throw StateError('A player can only get ready during handoff.');
    }
    state = state.copyWith(phase: AuctionPhase.bidding);
  }

  /// The current bidder locks in [amount].
  void submitBid(int amount) {
    if (state.phase != AuctionPhase.bidding) {
      throw StateError('A bid can only be submitted during bidding.');
    }

    final auction = state.auction;
    final bidder = state.bidder;
    if (bidder < 0 || bidder > 1) {
      throw StateError('The current bidder is invalid.');
    }

    if (auction.canBid(bidder)) {
      if (amount != 0 &&
          (amount < auction.config.minBid || amount > auction.maxBid(bidder))) {
        throw ArgumentError(
          'Bid must be 0 (pass) or between ${auction.config.minBid} and ${auction.maxBid(bidder)}.',
        );
      }
    } else if (amount != 0) {
      throw ArgumentError('A player with a full team must pass.');
    }

    final bids = List<int>.of(state.bids)..[bidder] = amount;
    final next = bidder + 1;

    // Player 2 still has to bid (and is allowed to).
    if (next < 2 && auction.canBid(next)) {
      state = state.copyWith(
        bids: bids,
        bidder: next,
        phase: AuctionPhase.handoff,
      );
      return;
    }

    // Everyone who can bid has bid: sell the lot.
    state = state.copyWith(
      auction: auction.resolve(bids),
      bids: const [0, 0],
      phase: AuctionPhase.reveal,
    );
  }

  /// Move on after the reveal.
  void nextLot() {
    if (state.phase != AuctionPhase.reveal) {
      throw StateError('The next lot is only available after a reveal.');
    }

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
