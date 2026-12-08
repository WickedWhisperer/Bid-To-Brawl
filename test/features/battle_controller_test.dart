import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/data/history_storage.dart';
import 'package:bid_to_brawl/features/history/history_controller.dart';
import 'package:bid_to_brawl/domain/battle.dart';
import 'package:bid_to_brawl/features/auction/auction_controller.dart';
import 'package:bid_to_brawl/features/battle/battle_controller.dart';

/// Plays a whole auction so the battle has teams to use.
void finishAuction(ProviderContainer container) {
  final auction = container.read(auctionControllerProvider.notifier);
  AuctionUiState ui() => container.read(auctionControllerProvider);

  var guard = 0;
  while (ui().phase != AuctionPhase.finished && guard++ < 100) {
    switch (ui().phase) {
      case AuctionPhase.handoff:
        auction.ready();
      case AuctionPhase.bidding:
        auction.submitBid(1);
      case AuctionPhase.reveal:
        auction.nextLot();
      case AuctionPhase.finished:
        break;
    }
  }
}

List<BattleAction?> allDefend(BattleState battle, int side) => [
  for (final f in battle.teams[side])
    f.isAlive ? const BattleAction(ActionType.defend) : null,
];

void main() {
  test('both players choose, then the round is reported', () {
    final storage = MemoryHistoryStorage();
    final container = ProviderContainer(
      overrides: [historyStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);
    finishAuction(container);

    final controller = container.read(battleControllerProvider.notifier);
    BattleUiState ui() => container.read(battleControllerProvider);

    controller.start();
    expect(ui().phase, BattlePhase.handoff);
    expect(ui().side, 0);

    controller.ready();
    expect(ui().phase, BattlePhase.choosing);
    controller.submitActions(allDefend(ui().battle, 0));
    expect(ui().phase, BattlePhase.handoff);
    expect(ui().side, 1);

    controller.ready();
    controller.submitActions(allDefend(ui().battle, 1));
    expect(ui().phase, BattlePhase.report);
    expect(ui().battle.round, 2);

    controller.nextRound();
    expect(ui().phase, BattlePhase.handoff);
    expect(ui().side, 0);
  });

  test(
    'a stalemate runs to the round limit and the healthier team wins',
    () async {
      final storage = MemoryHistoryStorage();
      final container = ProviderContainer(
        overrides: [historyStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      finishAuction(container);

      final controller = container.read(battleControllerProvider.notifier);
      BattleUiState ui() => container.read(battleControllerProvider);
      controller.start();

      var guard = 0;
      while (ui().phase != BattlePhase.over && guard++ < 200) {
        switch (ui().phase) {
          case BattlePhase.handoff:
            controller.ready();
          case BattlePhase.choosing:
            controller.submitActions(allDefend(ui().battle, ui().side));
          case BattlePhase.report:
            controller.nextRound();
          case BattlePhase.over:
            break;
        }
      }

      final battle = ui().battle;
      expect(ui().phase, BattlePhase.over);
      expect(battle.round, BattleState.maxRounds + 1);

      // Synergy bonuses can make total HP unequal, so the healthier team wins.
      // Equal HP is a draw.
      final hp0 = battle.totalHp(0);
      final hp1 = battle.totalHp(1);
      expect(battle.winner, hp0 == hp1 ? null : (hp0 > hp1 ? 0 : 1));
      // The finished battle was saved to the history.
      await pumpEventQueue();
      expect(container.read(historyControllerProvider).requireValue.length, 1);
      expect((await storage.load()).length, 1);
    },
  );
}
