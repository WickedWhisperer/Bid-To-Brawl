import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/character_portrait.dart';
import '../widgets/app_page_route.dart';
import 'auction_team_needs.dart';
import 'team_synergy_summary.dart';
import '../../domain/synergy.dart';
import '../battle/battle_matchup_preview_screen.dart';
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
        actions: [
          IconButton(
            tooltip: 'Restart auction',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () async {
              final restart = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Restart the auction?'),
                  content: const Text(
                    'All bids, purchased monsters and spent credits will be reset. '
                    'Both players will start again with a fresh lot order. Are you sure?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Keep bidding'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Yes, restart'),
                    ),
                  ],
                ),
              );
              if (restart == true && context.mounted) controller.newGame();
            },
          ),
        ],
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
                Navigator.of(context).push(
                  AppPageRoute<void>(
                    builder: (_) => BattleMatchupPreviewScreen(
                      teams: auction.teams,
                    ),
                  ),
                );
              },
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
  late int _bid = _clamp(
    widget.auction.currentLot.baseValue,
    widget.auction.config.minBid,
    widget.auction.maxBid(widget.player),
  );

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
            _AuctionCreditStrip(auction: a, player: widget.player),
            const SizedBox(height: 12),
            Text('YOUR SECRET BID', style: text.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.secondary,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            )),
            const SizedBox(height: 16),
            _CharacterCard(character: a.currentLot),
            const SizedBox(height: 12),
            AuctionTeamNeeds(
              team: a.teams[widget.player],
              candidate: a.currentLot,
            ),
            const SizedBox(height: 24),
            Text('$_bid', style: text.displayMedium),
            const SizedBox(height: 4),
            Text(
              'ADJUST YOUR BID',
              style: text.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
            Slider(
              min: _min.toDouble(),
              max: _max.toDouble(),
              value: _bid.toDouble(),
              divisions: (_max - _min).clamp(1, 100).toInt(),
              label: '$_bid credits',
              onChanged: (value) => setState(() => _bid = value.round()),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in const [-50, -10, 10, 25, 50])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: OutlinedButton(
                      onPressed: () => _change(d),
                      child: Text(d > 0 ? '+$d' : '$d'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Suggested value: ${a.currentLot.baseValue} credits  •  Maximum: $_max',
              style: text.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => widget.onBid(_bid),
                child: const Text('Lock in bid'),
              ),
            ),
            TextButton(
              onPressed: () => widget.onBid(0),
              child: const Text('Pass on this monster'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuctionCreditStrip extends StatelessWidget {
  const _AuctionCreditStrip({
    required this.auction,
    required this.player,
  });

  final AuctionState auction;
  final int player;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final remaining = auction.credits[player];
    final total = auction.config.startingCredits;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.secondary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_rounded, color: colors.tertiary, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PLAYER ${player + 1}  •  $remaining CREDITS',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  )),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : remaining / total,
                    minHeight: 6,
                    backgroundColor: colors.surfaceContainerHighest,
                    color: colors.tertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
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
    final colors = Theme.of(context).colorScheme;

    Widget stat(String label, int value, IconData icon) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, size: 17, color: colors.primary),
              const SizedBox(height: 3),
              Text('$value', style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Text(label, style: text.labelSmall),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primaryContainer.withValues(alpha: 0.55),
            colors.surfaceContainer,
            colors.surface,
          ],
        ),
        border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          CharacterPortrait(
            character: character,
            size: MediaQuery.sizeOf(context).width < 380 ? 112 : 142,
          ),
          const SizedBox(height: 10),
          Text(
            character.name,
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${character.element.symbol} ${character.element.label.toUpperCase()}  •  ${character.role.name.toUpperCase()}',
              style: text.labelSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              stat('HP', character.maxHp, Icons.favorite_rounded),
              const SizedBox(width: 7),
              stat('ATK', character.attack, Icons.flash_on_rounded),
              const SizedBox(width: 7),
              stat('DEF', character.defense, Icons.shield_rounded),
              const SizedBox(width: 7),
              stat('SPD', character.speed, Icons.speed_rounded),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Suggested value  •  ${character.baseValue} credits',
            style: text.labelMedium?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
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

class _AuctionRecap extends StatelessWidget {
  const _AuctionRecap({required this.auction});

  final AuctionState auction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('AUCTION RECAP', style: text.labelLarge?.copyWith(
          color: colors.primary, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 8),
        for (var player = 0; player < 2; player++) ...[
          if (player > 0) const Divider(height: 14),
          Row(children: [
            Expanded(child: Text('PLAYER ${player + 1}', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w900))),
            Text('${auction.teams[player].length} / ${auction.config.teamSize} monsters',
              style: text.labelMedium),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 12, runSpacing: 4, children: [
            Text('Spent: ${auctionCreditsSpent(auction, player)}'),
            Text('Remaining: ${auction.credits[player]}'),
            Text('Roles: ${auction.teams[player].map((c) => c.role).toSet().length}'),
            Text('Avg / monster: ${auction.teams[player].isEmpty ? 0 : (auctionCreditsSpent(auction, player) / auction.teams[player].length).round()}'),
          ]),
          const SizedBox(height: 4),
          Text(
            auction.teams[player].map((c) => c.name).join('  •  '),
            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ]),
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({
    required this.auction,
    required this.onStartBattle,
  });

  final AuctionState auction;
  final VoidCallback onStartBattle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text('Teams are set', style: text.headlineMedium),
        const SizedBox(height: 5),
        const Text('Review your line-up and team bonuses before battle.'),
        const SizedBox(height: 14),
        _AuctionRecap(auction: auction),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: 2,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, player) => _TeamColumn(
              player: player,
              auction: auction,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onStartBattle,
            icon: const Icon(Icons.sports_martial_arts_rounded),
            label: const Text('Start battle'),
          ),
        ),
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
    final colors = Theme.of(context).colorScheme;
    final team = auction.teams[player];
    final synergies = activeSynergies(team);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('PLAYER ${player + 1}', style: text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                )),
              ),
              Text(
                '${auction.credits[player]} credits left',
                style: text.labelLarge?.copyWith(color: colors.primary),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text('${team.length} monsters • ${team.map((c) => c.role).toSet().length} roles represented',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 12),
          for (final c in team)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CharacterPortrait(character: c, size: 54),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          Text('${c.element.symbol} ${c.element.label.toUpperCase()}  •  ${c.role.name.toUpperCase()}', style: text.labelSmall?.copyWith(
                            color: colors.primary,
                            letterSpacing: 0.8,
                          )),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 9,
                            runSpacing: 3,
                            children: [
                              _TeamStat(label: 'HP', value: c.maxHp.toString()),
                              _TeamStat(label: 'ATK', value: c.attack.toString()),
                              _TeamStat(label: 'DEF', value: c.defense.toString()),
                              _TeamStat(label: 'SPD', value: c.speed.toString()),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.bolt_rounded, color: colors.primary, size: 18),
              const SizedBox(width: 6),
              Text('TEAM SYNERGIES', style: text.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              )),
            ],
          ),
          const SizedBox(height: 8),
          if (synergies.isEmpty)
            Text('No active bonuses yet. Add different roles to unlock synergies.',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant))
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final synergy in synergies)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(synergy.name, style: text.labelLarge?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        )),
                        Text(synergy.description, style: text.labelSmall),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          TeamSynergySummary(team: team),
        ],
      ),
    );
  }
}

class _TeamStat extends StatelessWidget {
  const _TeamStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Text(
      '$label $value',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: colors.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
