import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/domain/auction.dart';
import 'package:bid_to_brawl/domain/roster.dart';

AuctionState newAuction() => AuctionState.start(pool: roster, seed: 42);

void main() {
  test('auction snapshots protect all collections from mutation', () {
    final state = newAuction();
    expect(() => state.lots.add(roster.first), throwsUnsupportedError);
    expect(() => state.credits[0] = 0, throwsUnsupportedError);
    expect(() => state.teams[0].add(roster.first), throwsUnsupportedError);

    final next = state.resolve([30, 20]);
    expect(() => next.lastResult!.bids[0] = 0, throwsUnsupportedError);
    expect(state.teams[0], isEmpty);
    expect(state.credits, [120, 120]);
  });

  test('recap calculates each player\'s total auction spend', () {
    var auction = newAuction().resolve([30, 20]).resolve([10, 15]);
    expect(auctionCreditsSpent(auction, 0), 30);
    expect(auctionCreditsSpent(auction, 1), 35);
  });

  test('starts with 6 lots and 120 credits each', () {
    final a = newAuction();
    expect(a.lots.length, 6);
    expect(a.credits, [120, 120]);
    expect(a.isFinished, false);
  });

  test('the same seed gives the same lot order', () {
    final first = newAuction().lots.map((c) => c.id).toList();
    final second = newAuction().lots.map((c) => c.id).toList();
    expect(first, second);
  });

  test('highest bid wins and pays its own bid', () {
    final a = newAuction().resolve([30, 20]);
    expect(a.lastResult!.winner, 0);
    expect(a.lastResult!.price, 30);
    expect(a.credits, [90, 120]);
    expect(a.teams[0].length, 1);
    expect(a.teams[1], isEmpty);
  });

  test('resolve does not change the old state', () {
    final a = newAuction();
    a.resolve([30, 20]);
    expect(a.credits, [120, 120]);
    expect(a.lotIndex, 0);
  });

  test('a tie goes to the player with fewer characters', () {
    final a = newAuction().resolve([30, 20]).resolve([10, 10]);
    expect(a.lastResult!.winner, 1);
  });

  test('ties between equal teams alternate', () {
    var a = newAuction().resolve([10, 10]);
    expect(a.lastResult!.winner, 0); // lot 0
    a = a.resolve([10, 10]);
    expect(a.lastResult!.winner, 1); // fewer characters
    a = a.resolve([10, 10]);
    expect(a.lastResult!.winner, 1); // lot 2, equal teams, second pair
  });

  test('must keep credits for the remaining empty slots', () {
    expect(() => newAuction().resolve([111, 10]), throwsArgumentError);
    expect(() => newAuction().resolve([110, 10]), returnsNormally);
  });

  test('players may pass, but nonzero bids must meet the minimum', () {
    final a = newAuction().resolve([0, 10]);
    expect(a.lastResult!.winner, 1);
    expect(a.lastResult!.price, 10);
    expect(a.credits, [120, 110]);
  });

  test('a full auction ends with 3 characters each', () {
    var a = newAuction();
    while (!a.isFinished) {
      a = a.resolve([a.canBid(0) ? a.config.minBid : 0, a.canBid(1) ? a.config.minBid : 0]);
    }
    expect(a.teams[0].length, 3);
    expect(a.teams[1].length, 3);
  });

  test('both players can pass and the tie-break awards the lot for free', () {
    final a = newAuction().resolve([0, 0]);
    expect(a.lastResult!.price, 0);
    expect(a.lastResult!.winner, 0);
    expect(a.credits, [120, 120]);
  });

  test('a positive bid below the minimum is rejected', () {
    expect(() => newAuction().resolve([1, 10]), throwsArgumentError);
  });

  test('cannot resolve after the auction is finished', () {
    var a = newAuction();
    while (!a.isFinished) {
      a = a.resolve([a.canBid(0) ? a.config.minBid : 0, a.canBid(1) ? a.config.minBid : 0]);
    }
    expect(() => a.resolve([1, 1]), throwsStateError);
  });
}
