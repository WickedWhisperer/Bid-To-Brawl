import 'package:material_ui/material_ui.dart' hide Element;

import '../../domain/character.dart';
import '../../domain/roster.dart';
import '../widgets/character_portrait.dart';

class MonsterCodexScreen extends StatefulWidget {
  const MonsterCodexScreen({super.key});

  @override
  State<MonsterCodexScreen> createState() => _MonsterCodexScreenState();
}

class _MonsterCodexScreenState extends State<MonsterCodexScreen> {
  String _query = '';
  Role? _roleFilter;
  Element? _elementFilter;
  final Set<String> _comparisonIds = <String>{};

  void _toggleComparison(Character character) {
    setState(() {
      if (_comparisonIds.contains(character.id)) {
        _comparisonIds.remove(character.id);
      } else if (_comparisonIds.length < 2) {
        _comparisonIds.add(character.id);
      }
    });
  }

  static const _signatureMoves = <String, String>{
    'tidebreaker': 'Tidal Break — sweeps forward in a rising water arc.',
    'quarry': 'Faultline Slam — drops its weight into a ground-shaking strike.',
    'emberwolf': 'Blazing Pounce — launches into a fast, airborne leap.',
    'nightjar': 'Umbral Blink — vanishes, then cuts through the target.',
    'glasswing': 'Prism Flutter — zigzags through the air in a fluttering dash.',
    'solace': 'Dawnflare — rises and releases a radiant burst.',
    'hexline': 'Rift Step — flickers through an arcane short-range warp.',
    'tangle': 'Briar Lash — coils back before snapping forward.',
  };

  static const _personalities = <String, String>{
    'tidebreaker': 'A steady guardian that turns the tide through control and endurance.',
    'quarry': 'A patient stone sentinel whose strength comes from weight and timing.',
    'emberwolf': 'A fierce striker that commits fully to every opening.',
    'nightjar': 'A swift shadow hunter that relies on speed and surprise.',
    'glasswing': 'A graceful aerial support that dances around danger.',
    'solace': 'A calm beacon that keeps its allies standing.',
    'hexline': 'A mysterious tactician that bends space to interrupt enemies.',
    'tangle': 'A stubborn wildling that catches opponents off guard.',
  };

  String _ability(Character c) => switch (c.role) {
    Role.tank => 'Shield Wall — guard the whole team.',
    Role.damage => 'Power Strike — deal double base attack damage.',
    Role.support => 'Mend — restore up to 25 HP to an ally.',
    Role.controller => 'Stun — make an enemy lose its next turn.',
  };

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final filteredRoster = roster.where((character) {
      final matchesName = character.name.toLowerCase().contains(query);
      final matchesRole = _roleFilter == null || character.role == _roleFilter;
      final matchesElement =
          _elementFilter == null || character.element == _elementFilter;
      return matchesName && matchesRole && matchesElement;
    }).toList();
    final selectedForComparison = roster.where((c) => _comparisonIds.contains(c.id)).toList();
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('MONSTER CODEX')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(
            'ARENA CHAMPIONS',
            style: text.labelLarge?.copyWith(
              color: colors.primary,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Learn each monster’s role, element, signature move and battle stats.',
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search monsters',
              hintText: 'Enter a monster name',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 12),
          Text('FILTER BY ROLE', style: text.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          )),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _roleFilter == null,
                onSelected: (_) => setState(() => _roleFilter = null),
              ),
              for (final role in Role.values)
                ChoiceChip(
                  label: Text(role.name[0].toUpperCase() + role.name.substring(1)),
                  selected: _roleFilter == role,
                  onSelected: (_) => setState(() => _roleFilter = role),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('FILTER BY ELEMENT', style: text.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          )),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _elementFilter == null,
                onSelected: (_) => setState(() => _elementFilter = null),
              ),
              for (final element in Element.values)
                ChoiceChip(
                  label: Text('${element.symbol} ${element.label}'),
                  selected: _elementFilter == element,
                  onSelected: (_) => setState(() => _elementFilter = element),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_comparisonIds.length == 2)
            _MonsterComparison(characters: selectedForComparison)
          else
            Text('COMPARE MONSTERS  •  SELECT UP TO 2 (${_comparisonIds.length}/2)'),
          const SizedBox(height: 10),
          if (filteredRoster.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: Text('No monsters match your search.')),
            ),
          for (final character in filteredRoster) ...[
            _MonsterEntry(
              character: character,
              personality: _personalities[character.id]!,
              signature: _signatureMoves[character.id]!,
              ability: _ability(character),
              isSelected: _comparisonIds.contains(character.id),
              canSelect: _comparisonIds.length < 2 || _comparisonIds.contains(character.id),
              onCompare: () => _toggleComparison(character),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}


class _MonsterComparison extends StatelessWidget {
  const _MonsterComparison({required this.characters});

  final List<Character> characters;

  @override
  Widget build(BuildContext context) {
    if (characters.length != 2) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    final first = characters[0];
    final second = characters[1];

    Widget row(String label, String a, String b) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(child: Text(a, textAlign: TextAlign.center)),
        SizedBox(width: 58, child: Text(label, textAlign: TextAlign.center,
          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w900))),
        Expanded(child: Text(b, textAlign: TextAlign.center)),
      ]),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(children: [
        const Text('MONSTER COMPARISON'),
        row('NAME', first.name, second.name),
        row('ROLE', first.role.name.toUpperCase(), second.role.name.toUpperCase()),
        row('ELEMENT', first.element.label, second.element.label),
        row('HP', '${first.maxHp}', '${second.maxHp}'),
        row('ATK', '${first.attack}', '${second.attack}'),
        row('DEF', '${first.defense}', '${second.defense}'),
        row('SPD', '${first.speed}', '${second.speed}'),
        row('VALUE', '${first.baseValue}', '${second.baseValue}'),
      ]),
    );
  }
}

class _MonsterEntry extends StatelessWidget {
  const _MonsterEntry({
    required this.character,
    required this.personality,
    required this.signature,
    required this.ability,
    required this.isSelected,
    required this.canSelect,
    required this.onCompare,
  });

  final Character character;
  final String personality;
  final String signature;
  final String ability;
  final bool isSelected;
  final bool canSelect;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget stat(String label, int value, IconData icon) => Expanded(
      child: Column(
        children: [
          Icon(icon, size: 17, color: colors.secondary),
          const SizedBox(height: 3),
          Text('$value', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          Text(label, style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CharacterPortrait(character: character, size: 92),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(character.name, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 5),
                    Text(
                      '${character.element.symbol} ${character.element.label.toUpperCase()}  •  ${character.role.name.toUpperCase()}',
                      style: text.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(personality, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              key: ValueKey('compare-${character.id}'),
              onPressed: canSelect ? onCompare : null,
              icon: Icon(isSelected ? Icons.check_circle : Icons.compare_arrows),
              label: Text(isSelected ? 'Selected' : 'Compare'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              stat('HP', character.maxHp, Icons.favorite_rounded),
              stat('ATK', character.attack, Icons.flash_on_rounded),
              stat('DEF', character.defense, Icons.shield_rounded),
              stat('SPD', character.speed, Icons.speed_rounded),
            ],
          ),
          const SizedBox(height: 12),
          _InfoLine(label: 'ABILITY', value: ability),
          const SizedBox(height: 6),
          _InfoLine(label: 'SIGNATURE', value: signature),
          const SizedBox(height: 6),
          _InfoLine(
            label: 'ELEMENT',
            value: 'Strong against ${character.element.advantageOver.label}.',
          ),
          Text(
            'Auction hint: ${character.baseValue} credits',
            style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.secondary,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Expanded(child: Text(value, style: Theme.of(context).textTheme.bodySmall)),
      ],
    );
  }
}
