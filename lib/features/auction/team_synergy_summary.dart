import 'package:material_ui/material_ui.dart';

import '../../domain/character.dart';
import '../../domain/synergy.dart';

/// Shows the combined stat bonuses that the team's active synergies grant.
class TeamSynergySummary extends StatelessWidget {
  const TeamSynergySummary({super.key, required this.team});

  final List<Character> team;

  @override
  Widget build(BuildContext context) {
    final synergies = activeSynergies(team);
    final hp = synergies.fold(0, (total, synergy) => total + synergy.hp);
    final attack = synergies.fold(0, (total, synergy) => total + synergy.attack);
    final defense = synergies.fold(0, (total, synergy) => total + synergy.defense);
    final speed = synergies.fold(0, (total, synergy) => total + synergy.speed);
    final bonuses = [
      if (hp > 0) '+$hp HP',
      if (attack > 0) '+$attack ATK',
      if (defense > 0) '+$defense DEF',
      if (speed > 0) '+$speed SPD',
    ];
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 18, color: colors.tertiary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TOTAL BATTLE BONUS', style: text.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                )),
                const SizedBox(height: 4),
                Text(
                  bonuses.isEmpty ? 'No stat bonuses active' : bonuses.join('  •  '),
                  style: text.bodySmall?.copyWith(
                    color: colors.tertiary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (bonuses.isNotEmpty)
                  Text(
                    'Applied to every monster on this team.',
                    style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
