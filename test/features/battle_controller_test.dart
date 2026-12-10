import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/data/history_storage.dart';
import 'package:bid_to_brawl/features/history/history_controller.dart';
import 'package:bid_to_brawl/domain/battle.dart';
import 'package:bid_to_brawl/features/auction/auction_controller.dart';
import 'package:bid_to_brawl/features/battle/battle_controller.dart';

void finishAuction(ProviderContainer container) {
  final auction=container.read(auctionControllerProvider.notifier);
  AuctionUiState ui()=>container.read(auctionControllerProvider);
  var guard=0;
  while(ui().phase!=AuctionPhase.finished&&guard++<100) {
    switch(ui().phase) {
      case AuctionPhase.handoff: auction.ready();
      case AuctionPhase.bidding:
        final current = ui();
        auction.submitBid(
          current.auction.canBid(current.bidder)
              ? current.auction.config.minBid
              : 0,
        );
      case AuctionPhase.reveal: auction.nextLot();
      case AuctionPhase.finished: break;
    }
  }
}

void main() {
  test('each monster locks one action and control follows speed order', () {
    final container=ProviderContainer();
    addTearDown(container.dispose);
    finishAuction(container);
    final controller=container.read(battleControllerProvider.notifier);
    BattleUiState ui()=>container.read(battleControllerProvider);
    controller.start();
    final first=ui().battle.activeTurn!;
    controller.ready();
    controller.submitAction(const BattleAction(ActionType.defend));
    expect(ui().phase,BattlePhase.report);
    expect(ui().battle.turnId,1);
    expect(ui().eventLog, ui().events);
    final firstTurnLog = ui().eventLog;
    controller.nextRound();
    final next=ui().battle.activeTurn!;
    expect(next.side==first.side,ui().phase==BattlePhase.choosing);
    expect(next.side!=first.side,ui().phase==BattlePhase.handoff);
    expect(ui().phase,isNot(BattlePhase.report));
    controller.ready();
    controller.submitAction(const BattleAction(ActionType.defend));
    expect(ui().eventLog.length, greaterThan(firstTurnLog.length));
  });

  test('a full match reaches its round limit and saves history', () async {
    final storage=MemoryHistoryStorage();
    final container=ProviderContainer(overrides:[historyStorageProvider.overrideWithValue(storage)]);
    addTearDown(container.dispose);
    finishAuction(container);
    final controller=container.read(battleControllerProvider.notifier);
    BattleUiState ui()=>container.read(battleControllerProvider);
    controller.start();
    var guard=0;
    while(ui().phase!=BattlePhase.over&&guard++<500) {
      switch(ui().phase) {
        case BattlePhase.handoff: controller.ready();
        case BattlePhase.choosing: controller.submitAction(const BattleAction(ActionType.defend));
        case BattlePhase.report: controller.nextRound();
        case BattlePhase.over: break;
      }
    }
    expect(ui().phase,BattlePhase.over);
    expect(ui().battle.round,BattleState.maxRounds+1);
    await pumpEventQueue();
    expect(container.read(historyControllerProvider).requireValue.length,1);
    expect((await storage.load()).length,1);

    controller.start();
    expect(ui().phase, anyOf(BattlePhase.handoff, BattlePhase.choosing));
    expect(ui().battle.round, 1);
    expect(ui().battle.turnId, 0);
    expect(ui().eventLog, isEmpty);
    for (final team in ui().battle.teams) {
      for (final fighter in team) {
        expect(fighter.hp, fighter.character.maxHp);
      }
    }
    await pumpEventQueue();
    expect((await storage.load()).length, 1);
  });
}
