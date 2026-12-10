import 'dart:math';

import 'character.dart';

/// Tunable numbers for an auction.
class AuctionConfig {
  const AuctionConfig({
    this.startingCredits = 120,
    this.teamSize = 3,
    this.minBid = 5,
  });

  final int startingCredits;
  final int teamSize;
  final int minBid;

  /// Two teams, so twice as many lots as slots on one team.
  int get lotCount => teamSize * 2;
}

/// What happened when one lot was sold.
class LotResult {
  LotResult({
    required this.character,
    required this.winner,
    required this.price,
    required List<int> bids,
  }) : bids = List<int>.unmodifiable(bids);

  final Character character;
  final int winner; // 0 or 1
  final int price;
  final List<int> bids;
}

/// A snapshot of the auction. Never edited: [resolve] returns a new one.
class AuctionState {
  AuctionState._({
    required this.config,
    required List<Character> lots,
    required this.lotIndex,
    required List<int> credits,
    required List<List<Character>> teams,
    this.lastResult,
  }) : lots = List<Character>.unmodifiable(lots),
       credits = List<int>.unmodifiable(credits),
       teams = List<List<Character>>.unmodifiable(
         teams.map((team) => List<Character>.unmodifiable(team)),
       );

  /// Starts an auction. The same [seed] always gives the same lot order.
  factory AuctionState.start({
    required List<Character> pool,
    required int seed,
    AuctionConfig config = const AuctionConfig(),
  }) {
    if (pool.length < config.lotCount) {
      throw ArgumentError('Need at least ${config.lotCount} characters.');
    }
    final shuffled = List<Character>.of(pool)..shuffle(Random(seed));
    return AuctionState._(
      config: config,
      lots: shuffled.take(config.lotCount).toList(),
      lotIndex: 0,
      credits: [config.startingCredits, config.startingCredits],
      teams: [<Character>[], <Character>[]],
    );
  }

  final AuctionConfig config;
  final List<Character> lots;
  final int lotIndex;
  final List<int> credits;
  final List<List<Character>> teams;
  final LotResult? lastResult;

  bool get isFinished => lotIndex >= lots.length;

  /// The character being sold. Only call when [isFinished] is false.
  Character get currentLot => lots[lotIndex];

  /// A player with a full team can't bid.
  bool canBid(int player) =>
      !isFinished && teams[player].length < config.teamSize;

  /// Highest legal bid: keep [AuctionConfig.minBid] for every other empty slot.
  int maxBid(int player) {
    final slotsAfter = config.teamSize - teams[player].length - 1;
    return credits[player] - slotsAfter * config.minBid;
  }

  /// Sells the current lot. [bids] has one entry per player.
  /// A player who can't bid must pass 0.
  AuctionState resolve(List<int> bids) {
    if (isFinished) throw StateError('The auction is already finished.');
    if (bids.length != 2) {
      throw ArgumentError('Need exactly one bid per player.');
    }

    for (var p = 0; p < 2; p++) {
      if (canBid(p)) {
        if (bids[p] != 0 &&
            (bids[p] < config.minBid || bids[p] > maxBid(p))) {
          throw ArgumentError(
            'Player $p bid ${bids[p]}; allowed 0 (pass) or ${config.minBid}-${maxBid(p)}.',
          );
        }
      } else if (bids[p] != 0) {
        throw ArgumentError('Player $p has a full team and cannot bid.');
      }
    }

    final winner = _pickWinner(bids);
    final price = bids[winner];

    final newCredits = List<int>.of(credits);
    newCredits[winner] -= price;

    final newTeams = [
      List<Character>.of(teams[0]),
      List<Character>.of(teams[1]),
    ];
    newTeams[winner].add(currentLot);

    return AuctionState._(
      config: config,
      lots: lots,
      lotIndex: lotIndex + 1,
      credits: newCredits,
      teams: newTeams,
      lastResult: LotResult(
        character: currentLot,
        winner: winner,
        price: price,
        bids: List<int>.of(bids),
      ),
    );
  }

  int _pickWinner(List<int> bids) {
    if (bids[0] != bids[1]) return bids[0] > bids[1] ? 0 : 1;
    // Tie 1: the player with fewer characters wins.
    if (teams[0].length != teams[1].length) {
      return teams[0].length < teams[1].length ? 0 : 1;
    }
    // Tie 2: teams are equal, so alternate on each pair of lots.
    return (lotIndex ~/ 2) % 2;
  }
}

/// Credits spent by a player across the completed and current draft.
int auctionCreditsSpent(AuctionState auction, int player) =>
    auction.config.startingCredits - auction.credits[player];
