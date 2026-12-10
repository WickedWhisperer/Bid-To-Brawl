import 'package:material_ui/material_ui.dart';

import '../../domain/character.dart';
import '../../domain/synergy.dart';
import '../widgets/app_page_route.dart';
import '../widgets/character_portrait.dart';
import 'battle_screen.dart';
import 'battle_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A final side-by-side look at both auction teams before battle begins.
class BattleMatchupPreviewScreen extends ConsumerWidget {
  const BattleMatchupPreviewScreen({
    super.key,
    required this.teams,
  });

  final List<List<Character>> teams;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Battle matchup')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  Text(
                    'THE ARENA IS READY',
                    textAlign: TextAlign.center,
                    style: text.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Review both line-ups and their elemental edges.',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _TeamSummary(player: 0, team: teams[0])),
                      const SizedBox(width: 10),
                      Expanded(child: _TeamSummary(player: 1, team: teams[1])),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _SectionHeading(title: 'ELEMENTAL MATCHUPS'),
                  const SizedBox(height: 8),
                  for (var side = 0; side < 2; side++) ...[
                    _MatchupList(
                      player: side,
                      team: teams[side],
                      opponents: teams[1 - side],
                    ),
                    if (side == 0) const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Strong matchups deal 50% more damage. Weak matchups deal 25% less. '
                      'Neutral matchups have no elemental damage change.',
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(battleControllerProvider.notifier).start();
                    Navigator.of(context).push(
                      AppPageRoute<void>(
                        builder: (_) => const BattleScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.sports_martial_arts_rounded),
                  label: const Text('Start battle'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamSummary extends StatelessWidget {
  const _TeamSummary({required this.player, required this.team});

  final int player;
  final List<Character> team;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final battleTeam = applySynergies(team);
    int total(int Function(Character) value) =>
        battleTeam.fold(0, (sum, monster) => sum + value(monster));
    final bonuses = activeSynergies(team);

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PLAYER ${player + 1}',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 9),
          for (final monster in team)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                children: [
                  CharacterPortrait(character: monster, size: 66),
                  const SizedBox(height: 4),
                  Text(
                    monster.name,
                    textAlign: TextAlign.center,
                    style: text.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${monster.element.symbol} ${monster.element.label}',
                    textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 12),
          _TotalStat(label: 'HP', value: total((c) => c.maxHp)),
          _TotalStat(label: 'ATK', value: total((c) => c.attack)),
          _TotalStat(label: 'DEF', value: total((c) => c.defense)),
          _TotalStat(label: 'SPD', value: total((c) => c.speed)),
          const SizedBox(height: 7),
          Text(
            bonuses.isEmpty
                ? 'No synergy bonuses'
                : bonuses.map((bonus) => bonus.name).join(' · '),
            style: text.labelSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalStat extends StatelessWidget {
  const _TotalStat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          Text(
            '$value',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _MatchupList extends StatelessWidget {
  const _MatchupList({
    required this.player,
    required this.team,
    required this.opponents,
  });

  final int player;
  final List<Character> team;
  final List<Character> opponents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PLAYER ${player + 1} ATTACKING EDGES',
            style: text.labelLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          for (final monster in team)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      monster.name,
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        for (final opponent in opponents)
                          _MatchupChip(
                            opponent: opponent,
                            matchup: monster.element.matchupAgainst(
                              opponent.element,
                            ),
                          ),
                      ],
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

class _MatchupChip extends StatelessWidget {
  const _MatchupChip({required this.opponent, required this.matchup});

  final Character opponent;
  final ElementalMatchup matchup;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = switch (matchup) {
      ElementalMatchup.strong => '↑',
      ElementalMatchup.weak => '↓',
      ElementalMatchup.neutral => '•',
    };
    final color = switch (matchup) {
      ElementalMatchup.strong => colors.primary,
      ElementalMatchup.weak => colors.error,
      ElementalMatchup.neutral => colors.onSurfaceVariant,
    };
    return Tooltip(
      message: '${opponent.name}: ${matchup.name}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(
          '${opponent.element.symbol}$label',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
