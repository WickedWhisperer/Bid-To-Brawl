import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/widgets/character_portrait.dart';
import '../../domain/synergy.dart';
import '../battle/battle_controller.dart';
import '../battle/battle_screen.dart';
import '../widgets/handoff_view.dart';
import '../../domain/auction.dart';
import '../../domain/character.dart';
import 'auction_controller.dart';

class AuctionScreen extends ConsumerWidget {
  const AuctionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // watch: redraw whenever the state changes.
    final ui = ref.watch(auctionControllerProvider);
    // read: just grab the controller to call methods on it.
    final controller = ref.read(auctionControllerProvider.notifier);
    final auction = ui.auction;

    // After a sale, lotIndex has already moved on, so step back one to show
    // the lot that was just sold.
    final lotNumber = ui.phase == AuctionPhase.reveal
        ? auction.lotIndex
        : auction.lotIndex + 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          ui.phase == AuctionPhase.finished
              ? 'Auction complete'
              : 'Lot $lotNumber of ${auction.lots.length}',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: switch (ui.phase) {
            AuctionPhase.handoff => HandoffView(
              player: ui.bidder,
              message: 'Pass the phone over. Bids stay secret until both players have bid.',
              onReady: controller.ready,
            ),
            AuctionPhase.bidding => _Bidding(
              // A new key makes Flutter build a fresh bid picker for each
              // player and lot, so the old number doesn't carry over.
              key: ValueKey('${auction.lotIndex}-${ui.bidder}'),
              auction: auction,
              player: ui.bidder,
              onBid: controller.submitBid,
            ),
            AuctionPhase.reveal => _Reveal(
              result: auction.lastResult!,
              auction: auction,
              onNext: controller.nextLot,
            ),
            AuctionPhase.finished => _Finished(
              auction: auction,
              onStartBattle: () {
                ref.read(battleControllerProvider.notifier).start();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const BattleScreen()),
                );
              },
              onRestart: controller.newGame,
            ),
          },
        ),
      ),
    );
  }
}

int _clamp(int value, int low, int high) =>
    value < low ? low : (value > high ? high : value);

class _Bidding extends StatefulWidget {
  const _Bidding({
    super.key,
    required this.auction,
    required this.player,
    required this.onBid,
  });

  final AuctionState auction;
  final int player;
  final ValueChanged<int> onBid;

  @override
  State<_Bidding> createState() => _BiddingState();
}

class _BiddingState extends State<_Bidding> {
  late int _bid = widget.auction.config.minBid;

  int get _min => widget.auction.config.minBid;
  int get _max => widget.auction.maxBid(widget.player);

  void _change(int delta) {
    setState(() => _bid = _clamp(_bid + delta, _min, _max));
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.auction;
    final text = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Player ${widget.player + 1}', style: text.headlineMedium),
            const SizedBox(height: 4),
            Text('Credits: ${a.credits[widget.player]}  |  Max bid: $_max'),
            const SizedBox(height: 16),
            _CharacterCard(character: a.currentLot),
            const SizedBox(height: 24),
            Text('$_bid', style: text.displayMedium),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final d in const [-10, -1, 1, 10])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: OutlinedButton(
                      onPressed: () => _change(d),
                      child: Text(d > 0 ? '+$d' : '$d'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => widget.onBid(_bid),
              child: const Text('Lock in bid'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({required this.character});

  final Character character;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CharacterPortrait(character: character, size: 110),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(character.name, style: text.headlineSmall),
                  Text(
                    character.role.name.toUpperCase(),
                    style: text.labelLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'HP ${character.maxHp}   ATK ${character.attack}   '
                    'DEF ${character.defense}   SPD ${character.speed}',
                  ),
                  const SizedBox(height: 4),
                  Text('Suggested value: ${character.baseValue}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.result,
    required this.auction,
    required this.onNext,
  });

  final LotResult result;
  final AuctionState auction;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Player ${result.winner + 1} wins ${result.character.name}!',
              style: text.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text('Paid ${result.price} credits'),
            Text(
              'Bids: Player 1 = ${result.bids[0]}, '
              'Player 2 = ${result.bids[1]}',
            ),
            const SizedBox(height: 16),
            _CharacterCard(character: result.character),
            const SizedBox(height: 16),
            Text(
              'Credits left: P1 ${auction.credits[0]}  |  '
              'P2 ${auction.credits[1]}',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onNext,
              child: Text(auction.isFinished ? 'See teams' : 'Next lot'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({
    required this.auction,
    required this.onStartBattle,
    required this.onRestart,
  });

  final AuctionState auction;
  final VoidCallback onStartBattle;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text('Teams are set', style: text.headlineMedium),
        const SizedBox(height: 16),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var p = 0; p < 2; p++)
                Expanded(
                  child: _TeamColumn(player: p, auction: auction),
                ),
            ],
          ),
        ),
        FilledButton(
          onPressed: onStartBattle,
          child: const Text('Start battle'),
        ),
        TextButton(onPressed: onRestart, child: const Text('Re-run auction')),
      ],
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({required this.player, required this.auction});

  final int player;
  final AuctionState auction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final synergies = activeSynergies(auction.teams[player]);
    return Column(
      children: [
        Text('Player ${player + 1}', style: text.titleLarge),
        Text('${auction.credits[player]} credits left'),
        const SizedBox(height: 8),
        for (final c in auction.teams[player])
          Card(
            child: ListTile(
              dense: true,
              leading: CharacterPortrait(character: c, size: 40),
              title: Text(c.name),
              subtitle: Text(c.role.name),
            ),
          ),
        const SizedBox(height: 8),
        if (synergies.isEmpty)
          const Text('No team bonus')
        else
          for (final s in synergies)
            Text('${s.name}: ${s.description}', textAlign: TextAlign.center),
      ],
    );
  }
}
