import 'package:flame/game.dart' show GameWidget;

import 'battle_arena.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/battle.dart';
import '../../domain/character.dart';
import '../widgets/handoff_view.dart';
import '../widgets/character_portrait.dart';
import 'battle_controller.dart';

String abilityName(Role role) => switch (role) {
  Role.tank => 'Shield Wall',
  Role.damage => 'Power Strike',
  Role.support => 'Mend',
  Role.controller => 'Stun',
};

String _optionLabel(ActionType option, Fighter fighter) => switch (option) {
  ActionType.attack => 'Attack',
  ActionType.defend => 'Defend',
  ActionType.ability =>
    fighter.cooldown > 0
        ? '${abilityName(fighter.character.role)} (${fighter.cooldown})'
        : abilityName(fighter.character.role),
};

/// Turns one event into a line of text for the round report.
String describeEvent(BattleEvent e, BattleState battle) {
  String name(int side, int index) =>
      'P${side + 1} ${battle.teams[side][index].character.name}';

  final actor = name(e.actorSide, e.actorIndex);
  final target = e.targetSide == null
      ? ''
      : name(e.targetSide!, e.targetIndex!);

  return switch (e.type) {
    BattleEventType.attack => '$actor hits $target for ${e.amount}',
    BattleEventType.powerStrike =>
      '$actor power-strikes $target for ${e.amount}',
    BattleEventType.mend => '$actor heals $target for ${e.amount}',
    BattleEventType.stun => '$actor stuns $target',
    BattleEventType.stunned => '$actor is stunned and loses its turn',
    BattleEventType.defend => '$actor braces for impact',
    BattleEventType.shieldWall => '$actor raises a Shield Wall',
    BattleEventType.knockedOut => '$actor is knocked out!',
  };
}

class BattleScreen extends ConsumerWidget {
  const BattleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(battleControllerProvider);
    final controller = ref.read(battleControllerProvider.notifier);
    final battle = ui.battle;

    // After a round, `round` has already moved on, so step back one.
    final roundNumber = ui.phase == BattlePhase.report
        ? battle.round - 1
        : battle.round;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          ui.phase == BattlePhase.over ? 'Battle over' : 'Round $roundNumber',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (ui.phase != BattlePhase.report) ...[
                _TeamStatus(battle: battle),
                const Divider(height: 24),
              ],
              Expanded(
                child: switch (ui.phase) {
                  BattlePhase.handoff => HandoffView(
                    player: ui.side,
                    message: 'Pass the phone over. Your picks stay secret until both players have chosen.',
                    onReady: controller.ready,
                  ),
                  BattlePhase.choosing => _Choosing(
                    key: ValueKey('${battle.round}-${ui.side}'),
                    battle: battle,
                    side: ui.side,
                    onConfirm: controller.submitActions,
                  ),
                  BattlePhase.report => _Report(
                    key: ValueKey('report-${battle.round}'),
                    before: ui.before,
                    battle: battle,
                    events: ui.events,
                    onNext: controller.nextRound,
                  ),
                  BattlePhase.over => _Over(
                    winner: battle.winner,
                    onBack: () =>
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamStatus extends StatelessWidget {
  const _TeamStatus({required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var side = 0; side < 2; side++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Player ${side + 1}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final f in battle.teams[side]) _FighterBar(fighter: f),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FighterBar extends StatelessWidget {
  const _FighterBar({required this.fighter});

  final Fighter fighter;

  @override
  Widget build(BuildContext context) {
    final c = fighter.character;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Opacity(
        opacity: fighter.isAlive ? 1 : 0.4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fighter.isAlive
                  ? '${c.name}  ${fighter.hp}/${c.maxHp}'
                  : '${c.name}  KO',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            LinearProgressIndicator(value: fighter.hp / c.maxHp),
          ],
        ),
      ),
    );
  }
}

class _Choosing extends StatefulWidget {
  const _Choosing({
    super.key,
    required this.battle,
    required this.side,
    required this.onConfirm,
  });

  final BattleState battle;
  final int side;
  final ValueChanged<List<BattleAction?>> onConfirm;

  @override
  State<_Choosing> createState() => _ChoosingState();
}

class _ChoosingState extends State<_Choosing> {
  late final List<ActionType?> _types = List<ActionType?>.filled(
    widget.battle.teams[widget.side].length,
    null,
  );
  late final List<int?> _targets = List<int?>.filled(
    widget.battle.teams[widget.side].length,
    null,
  );

  BattleState get _battle => widget.battle;
  int get _side => widget.side;
  List<Fighter> get _team => _battle.teams[_side];

  bool get _allChosen {
    for (var i = 0; i < _team.length; i++) {
      if (_team[i].isAlive && _types[i] == null) return false;
    }
    return true;
  }

  void _pickType(int i, ActionType type) {
    setState(() {
      _types[i] = type;
      // Pre-select the first valid target; the player can change it.
      _targets[i] = switch (_battle.targetKind(_side, i, type)) {
        TargetKind.none => null,
        TargetKind.enemy => _battle.livingIndices(1 - _side).first,
        TargetKind.ally => _battle.livingIndices(_side).first,
      };
    });
  }

  void _confirm() {
    widget.onConfirm([
      for (var i = 0; i < _team.length; i++)
        _team[i].isAlive ? BattleAction(_types[i]!, target: _targets[i]) : null,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Player ${_side + 1}: choose actions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < _team.length; i++)
                if (_team[i].isAlive) _fighterCard(i),
            ],
          ),
        ),
        FilledButton(
          onPressed: _allChosen ? _confirm : null,
          child: const Text('Confirm'),
        ),
      ],
    );
  }

  Widget _fighterCard(int i) {
    final fighter = _team[i];
    final type = _types[i];
    final kind = type == null
        ? TargetKind.none
        : _battle.targetKind(_side, i, type);
    final targetSide = kind == TargetKind.ally ? _side : 1 - _side;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CharacterPortrait(character: fighter.character, size: 58),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fighter.character.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${fighter.character.role.name.toUpperCase()}  •  ${fighter.hp}/${fighter.character.maxHp} HP',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                if (type != null)
                  const Icon(Icons.check_circle_rounded, color: Colors.green),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final option in ActionType.values)
                  ChoiceChip(
                    label: Text(_optionLabel(option, fighter)),
                    selected: type == option,
                    // A fighter on cooldown can't pick its ability.
                    onSelected:
                        option == ActionType.ability &&
                            !_battle.canUseAbility(_side, i)
                        ? null
                        : (_) => _pickType(i, option),
                  ),
              ],
            ),
            if (kind != TargetKind.none) ...[
              const SizedBox(height: 8),
              Text(kind == TargetKind.ally ? 'Target ally' : 'Target enemy'),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in _battle.livingIndices(targetSide))
                    ChoiceChip(
                      label: Text(_battle.teams[targetSide][t].character.name),
                      selected: _targets[i] == t,
                      onSelected: (_) => setState(() => _targets[i] = t),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Report extends StatefulWidget {
  const _Report({
    super.key,
    required this.before,
    required this.battle,
    required this.events,
    required this.onNext,
  });

  final BattleState before;
  final BattleState battle;
  final List<BattleEvent> events;
  final VoidCallback onNext;

  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  bool _done = false;

  // Created once per round (thanks to the key) so a rebuild never restarts it.
  late final BattleArena _arena = BattleArena(
    before: widget.before,
    events: widget.events,
    onFinished: () {
      if (mounted) setState(() => _done = true);
    },
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: GameWidget(game: _arena)),
        const SizedBox(height: 8),
        // A short text log of the same events, for reading along.
        SizedBox(
          height: 90,
          child: ListView(
            children: [
              for (final e in widget.events)
                Text(
                  describeEvent(e, widget.battle),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: widget.onNext,
          child: Text(
            !_done
                ? 'Skip'
                : widget.battle.isOver
                ? 'See result'
                : 'Next round',
          ),
        ),
      ],
    );
  }
}

class _Over extends StatelessWidget {
  const _Over({required this.winner, required this.onBack});

  final int? winner;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final w = winner;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.primaryContainer.withValues(alpha: 0.8),
              colors.surfaceContainer,
              colors.surface,
            ],
          ),
          border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: colors.primary.withValues(alpha: 0.14),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              w == null ? Icons.handshake_rounded : Icons.emoji_events_rounded,
              size: 72,
              color: colors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              w == null ? "It's a draw!" : 'Player ${w + 1} wins!',
              textAlign: TextAlign.center,
              style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              w == null ? 'Both teams fought to a standstill.' : 'Victory belongs to the strongest team.',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.home_rounded),
                label: const Text('Back to menu'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
