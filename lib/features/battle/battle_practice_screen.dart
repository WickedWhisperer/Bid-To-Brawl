import 'package:material_ui/material_ui.dart';

import '../../domain/battle.dart';
import '../../domain/character.dart';
import '../../domain/roster.dart';

class BattlePracticeScreen extends StatefulWidget {
  const BattlePracticeScreen({super.key});

  @override
  State<BattlePracticeScreen> createState() => _BattlePracticeScreenState();
}

class _BattlePracticeScreenState extends State<BattlePracticeScreen> {
  Character _selected = roster.first;
  late BattleState _battle = _newBattle();
  String _lastAction = 'Choose an action to begin the practice round.';

  static const Character _trainingDummy = Character(
    id: 'training-dummy',
    name: 'Training Dummy',
    role: Role.tank,
    maxHp: 180,
    attack: 12,
    defense: 4,
    speed: 3,
    baseValue: 0,
    element: Element.earth,
  );

  BattleState _newBattle() => BattleState.start([_selected], const [_trainingDummy]);

  void _select(Character character) {
    setState(() {
      _selected = character;
      _battle = _newBattle();
      _lastAction = 'Practice reset. Choose an action.';
    });
  }

  void _act(ActionType type) {
    final fighter = _battle.teams[0][0];
    if (_battle.isOver || !fighter.isAlive) return;
    final kind = _battle.targetKind(0, 0, type);
    final action = BattleAction(
      type,
      target: kind == TargetKind.none ? null : 0,
    );
    final result = _battle.resolveRound([
      [action],
      [const BattleAction(ActionType.attack, target: 0)],
    ]);
    setState(() {
      _battle = result.state;
      _lastAction = result.events.isEmpty
          ? 'No action was recorded.'
          : result.events.map((event) {
              switch (event.type) {
                case BattleEventType.attack:
                  return 'Attack dealt ${event.amount} damage.';
                case BattleEventType.powerStrike:
                  return 'Power Strike dealt ${event.amount} damage.';
                case BattleEventType.defend:
                  return 'You defended against the incoming attack.';
                case BattleEventType.shieldWall:
                  return 'Shield Wall protected your team.';
                case BattleEventType.mend:
                  return 'Mend restored ${event.amount} HP.';
                case BattleEventType.stun:
                  return 'The training dummy was stunned.';
                case BattleEventType.stunned:
                  return 'A fighter lost its turn to stun.';
                case BattleEventType.knockedOut:
                  return 'A fighter was knocked out.';
              }
            }).join(' ');
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final player = _battle.teams[0][0];
    final enemy = _battle.teams[1][0];
    final finished = _battle.isOver;

    return Scaffold(
      appBar: AppBar(title: const Text('Battle practice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('CHOOSE YOUR TRAINER', style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: colors.primary, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 8),
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final character in roster)
              ChoiceChip(
                label: Text(character.name),
                selected: character.id == _selected.id,
                onSelected: (_) => _select(character),
              ),
          ]),
          const SizedBox(height: 18),
          Text('PRACTICE MATCHUP', style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 8),
          _PracticeFighterCard(name: player.character.name, hp: player.hp,
            maxHp: player.character.maxHp, subtitle: '${player.character.role.name.toUpperCase()} • YOU'),
          const SizedBox(height: 8),
          Center(child: Text('VS', style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: colors.primary, fontWeight: FontWeight.w900))),
          const SizedBox(height: 8),
          _PracticeFighterCard(name: enemy.character.name, hp: enemy.hp,
            maxHp: enemy.character.maxHp, subtitle: 'TRAINING OPPONENT'),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(_lastAction, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(height: 14),
          if (finished) ...[
            Text(
              player.isAlive ? 'PRACTICE COMPLETE — YOU WIN' : 'PRACTICE COMPLETE — TRY AGAIN',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.primary, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => setState(() {
                _battle = _newBattle();
                _lastAction = 'Practice reset. Choose an action.';
              }),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Try again'),
            ),
          ] else ...[
            Text('YOUR ACTION', style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => _act(ActionType.attack),
              icon: const Icon(Icons.flash_on_rounded),
              label: const Text('Attack'),
            ),
            const SizedBox(height: 7),
            OutlinedButton.icon(
              onPressed: () => _act(ActionType.defend),
              icon: const Icon(Icons.shield_rounded),
              label: const Text('Defend'),
            ),
            const SizedBox(height: 7),
            OutlinedButton.icon(
              onPressed: player.cooldown == 0
                  ? () => _act(ActionType.ability)
                  : null,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(player.cooldown == 0
                  ? '${_abilityName(_selected.role)}'
                  : '${_abilityName(_selected.role)} • ${player.cooldown}T cooldown'),
            ),
            const SizedBox(height: 8),
            Text(
              _abilityHint(_selected.role),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  String _abilityName(Role role) => switch (role) {
    Role.tank => 'Shield Wall',
    Role.damage => 'Power Strike',
    Role.support => 'Mend',
    Role.controller => 'Stun',
  };

  String _abilityHint(Role role) => switch (role) {
    Role.tank => 'Guard yourself against incoming damage.',
    Role.damage => 'Deal double attack damage to the opponent.',
    Role.support => 'Restore up to 25 HP. In this solo drill, Mend targets you.',
    Role.controller => 'Stun the opponent so it loses its next turn.',
  };
}

class _PracticeFighterCard extends StatelessWidget {
  const _PracticeFighterCard({
    required this.name,
    required this.hp,
    required this.maxHp,
    required this.subtitle,
  });

  final String name;
  final int hp;
  final int maxHp;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(subtitle, style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Text(name, style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900))),
          Text('$hp / $maxHp'.replaceAll('$', ''), style: Theme.of(context).textTheme.labelMedium),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (hp / maxHp).clamp(0.0, 1.0)),
      ]),
    );
  }
}
