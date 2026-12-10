import 'package:material_ui/material_ui.dart';

import '../../domain/character.dart';
import '../../domain/synergy.dart';

/// A private bidding reminder showing team roles and the value a lot could add.
class AuctionTeamNeeds extends StatelessWidget {
  const AuctionTeamNeeds({
    super.key,
    required this.team,
    this.candidate,
  });

  final List<Character> team;
  final Character? candidate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final ownedRoles = team.map((character) => character.role).toSet();
    final missingRoles = Role.values
        .where((role) => !ownedRoles.contains(role))
        .toList();
    final currentSynergies = activeSynergies(team);
    final projectedSynergies = candidate == null
        ? currentSynergies
        : activeSynergies([...team, candidate!]);
    final unlockedSynergies = projectedSynergies
        .where((synergy) => !currentSynergies.contains(synergy))
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR TEAM SO FAR', style: text.labelLarge?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          )),
          const SizedBox(height: 7),
          Text(
            team.isEmpty
                ? 'No monsters drafted yet.'
                : team.map((character) => character.role.name.toUpperCase()).join('  •  '),
            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                missingRoles.isEmpty ? Icons.check_circle_rounded : Icons.lightbulb_outline_rounded,
                size: 17,
                color: missingRoles.isEmpty ? colors.tertiary : colors.primary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  missingRoles.isEmpty
                      ? 'You have all four roles covered.'
                      : 'Roles to consider: ${missingRoles.map((role) => role.name.toUpperCase()).join(', ')}',
                  style: text.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (currentSynergies.isNotEmpty || candidate != null) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: colors.outlineVariant),
            const SizedBox(height: 8),
            Text('TEAM SYNERGY', style: text.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            )),
            if (currentSynergies.isNotEmpty)
              for (final synergy in currentSynergies)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    'Active: ${synergy.name} — ${synergy.description}',
                    style: text.bodySmall?.copyWith(color: colors.tertiary),
                  ),
                ),
            if (candidate != null)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  unlockedSynergies.isEmpty
                      ? 'Winning ${candidate!.name} will not unlock a new synergy.'
                      : 'If you win ${candidate!.name}: ${unlockedSynergies.map((s) => '${s.name} (+${s.description})').join(', ')}',
                  style: text.bodySmall?.copyWith(
                    color: unlockedSynergies.isEmpty
                        ? colors.onSurfaceVariant
                        : colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
