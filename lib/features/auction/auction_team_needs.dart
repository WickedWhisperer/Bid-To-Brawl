import 'package:material_ui/material_ui.dart';

import '../../domain/character.dart';

/// A private bidding reminder showing which team roles are still missing.
class AuctionTeamNeeds extends StatelessWidget {
  const AuctionTeamNeeds({super.key, required this.team});

  final List<Character> team;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final ownedRoles = team.map((character) => character.role).toSet();
    const roles = Role.values;
    final missingRoles = roles.where((role) => !ownedRoles.contains(role)).toList();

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
        ],
      ),
    );
  }
}
