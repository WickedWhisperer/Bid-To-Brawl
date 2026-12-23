import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bid_to_brawl/auction/ai_bidder.dart';
import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/auction/auction_event.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final monsters =
      (jsonDecode(
        File('assets/data/monsters.json').readAsStringSync(),
      ) as List).map((value) {
        return MonsterDef.fromJson(value as Map<String, dynamic>);
      }).toList();
  final items =
      (jsonDecode(
        File('assets/data/items.json').readAsStringSync(),
      ) as List).map((value) {
        return ItemDef.fromJson(value as Map<String, dynamic>);
      }).toList();

  test('draft filters boss and applies reserve limits', () {
    final engine = AuctionEngine.forMonsterDraft(
      playableMonsters: monsters,
      isLocalPvp: false,
      startingGold: 200,
      random: Random(1),
    );
    engine.startAuction();

    expect(engine.lots, hasLength(6));
    expect(engine.lots.any((lot) => lot.id == 'dreadmonarch'), isFalse);
    engine.bidder('p1').gold = 200;
    expect(engine.maxAllowedBid('p1'), 100);
    expect(engine.canBid('p1', 101), isFalse);
    expect(() => engine.placeBid('p1', 101), throwsArgumentError);
  });

  test('auction sells lot after pass and closes the auction', () {
    final engine = AuctionEngine.forPvpBonusLot(
      allItems: items,
      p1Gold: 1000,
      p2Gold: 1000,
      random: Random(1),
    );
    engine.startAuction();
    final events = <AuctionEvent>[
      ...engine.placeBid('p1', engine.currentLot!.startingBid),
      ...engine.pass('p2'),
    ];

    expect(
      events.whereType<GoingWarning>().map((event) => event.step),
      [1, 2],
    );
    expect(events.whereType<LotSold>(), hasLength(1));
    expect(engine.currentLot, isNull);
    expect(engine.bidder('p1').totalSpent, engine.results.single.winningBid);
  });

  test('intermission creates key, unowned rune, and consumable lots', () {
    final engine = AuctionEngine.forIntermission(
      allItems: items,
      keyId: 'ember_key',
      playerGold: 500,
      ownedRuneIds: ['strength_rune', 'speed_rune', 'life_rune'],
      random: Random(2),
    );

    expect(engine.lots, hasLength(3));
    expect(engine.lots.first.isRequiredKey, isTrue);
    expect(engine.lots[1].id, 'aegis_rune');
    expect(engine.lots.last.itemDef!.kind, ItemKind.consumable);
  });

  test('AI respects legal bid and item cap', () {
    final engine = AuctionEngine.forIntermission(
      allItems: items,
      keyId: 'tide_key',
      playerGold: 1000,
      ownedRuneIds: [],
      random: Random(1),
    );
    engine.startAuction();

    for (final personality in AiBidderPersonality.values) {
      final action = AIBidder(
        personality,
        random: Random(1),
      ).chooseAction(engine, 'p2');
      if (action.isPass) {
        continue;
      }

      expect(action.bidAmount, lessThanOrEqualTo(engine.maxAllowedBid('p2')));
      expect(action.bidAmount, lessThanOrEqualTo(engine.currentLot!.aiMaxCap!));
    }
  });

  test('timeout advances the active bidder and settles a leading bid', () {
    final engine = AuctionEngine.forPvpBonusLot(
      allItems: items,
      p1Gold: 1000,
      p2Gold: 1000,
      random: Random(4),
    );
    engine.startAuction();
    final leadingBid = engine.currentLot!.startingBid;
    engine.placeBid('p1', leadingBid);

    final events = engine.handleTimeout();

    expect(events.whereType<LotSold>(), hasLength(1));
    expect(engine.isFinished, isTrue);
    expect(engine.results.single.winnerId, 'p1');
    expect(engine.bidder('p1').gold, 1000 - leadingBid);
  });

  test('unclaimed required key closes cleanly instead of soft-locking', () {
    final key = items.firstWhere((item) => item.id == 'ember_key');
    final engine = AuctionEngine.forKeyReauction(
      keyItem: key,
      playerGold: 0,
      brokerGold: 1000,
      random: Random(2),
    );
    engine.startAuction();

    final firstPass = engine.pass('p1');
    expect(firstPass.whereType<LotUnsold>(), isEmpty);
    final finalPass = engine.pass('p2');

    expect(finalPass.whereType<LotUnsold>(), hasLength(1));
    expect(engine.isFinished, isTrue);
    expect(engine.currentLot, isNull);
    expect(engine.results.single.wasUnsold, isTrue);
    expect(engine.summary.missedKeyIds, ['ember_key']);
  });

}
