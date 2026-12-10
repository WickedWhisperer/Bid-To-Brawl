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
    BattleEventType.attack =>
      '$actor hits $target for ${e.amount}${_matchupNote(e.matchup)}',
    BattleEventType.powerStrike =>
      '$actor power-strikes $target for ${e.amount}${_matchupNote(e.matchup)}',
    BattleEventType.mend => '$actor heals $target for ${e.amount}',
    BattleEventType.stun => '$actor stuns $target',
    BattleEventType.stunned => '$actor is stunned and loses its turn',
    BattleEventType.defend => '$actor braces for impact',
    BattleEventType.shieldWall => '$actor raises a Shield Wall',
    BattleEventType.knockedOut => '$actor is knocked out!',
  };
}

String _matchupNote(ElementalMatchup matchup) => switch (matchup) {
  ElementalMatchup.strong => ' • SUPER EFFECTIVE',
  ElementalMatchup.weak => ' • RESISTED',
  ElementalMatchup.neutral => '',
};

/// Summarizes the predicted damage and whether it will knock out the target.
String damagePreviewSummary({required int damage, required int targetHp}) {
  final outcome = damage >= targetHp
      ? 'KNOCKOUT'
      : '${targetHp - damage} HP remaining';
  return 'Estimated damage: $damage • $outcome';
}

/// Describes only effects currently represented by the battle rules.
/// Stun lasts until the affected fighter's next scheduled turn; guard lasts
/// until the current round ends. Cooldown is shown separately from effects.
List<String> fighterStatusEffectLabels(Fighter fighter) => [
  if (fighter.stunned) 'STUN · NEXT TURN',
  if (fighter.guarded) 'GUARD · THIS ROUND',
  if (fighter.cooldown > 0) 'ABILITY · ${fighter.cooldown}T COOLDOWN',
];

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
            Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class BattleScreen extends ConsumerWidget {
  const BattleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(battleControllerProvider);
    final controller = ref.read(battleControllerProvider.notifier);
    final battle = ui.battle;

    final roundNumber = battle.round;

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
                if (ui.phase != BattlePhase.over) _TurnQueue(battle: battle),
                const Divider(height: 24),
              ],
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  reverseDuration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final offset = Tween<Offset>(
                      begin: const Offset(0, 0.025),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: offset, child: child),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(ui.phase),
                    child: switch (ui.phase) {
                      BattlePhase.handoff => HandoffView(
                        player: ui.side,
                        message: 'Pass the phone to Player ${ui.side + 1}. ${battle.teams[ui.side][ui.activeIndex].character.name} is up next.',
                        onReady: controller.ready,
                      ),
                      BattlePhase.choosing => _Choosing(
                        key: ValueKey('${battle.turnId}-${ui.side}-${ui.activeIndex}'),
                        battle: battle,
                        side: ui.side,
                        fighterIndex: ui.activeIndex,
                        onConfirm: controller.submitAction,
                      ),
                      BattlePhase.report => _Report(
                        key: ValueKey('report-${battle.turnId}'),
                        before: ui.before,
                        battle: battle,
                        events: ui.events,
                        eventLog: ui.eventLog,
                        onNext: controller.nextRound,
                      ),
                      BattlePhase.over => _Over(
                        battle: battle,
                        winner: battle.winner,
                        eventLog: ui.eventLog,
                        onRematch: controller.start,
                        onBack: () =>
                            Navigator.of(context)
                                .popUntil((route) => route.isFirst),
                      ),
                    },
                  ),
                ),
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
    final active = battle.activeTurn;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 350;
        final panels = [
          for (var side = 0; side < 2; side++)
            _TeamPanel(
              battle: battle,
              side: side,
              active: active,
            ),
        ];
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < panels.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                panels[i],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final panel in panels) Expanded(child: panel),
          ],
        );
      },
    );
  }
}

class _TeamPanel extends StatelessWidget {
  const _TeamPanel({
    required this.battle,
    required this.side,
    required this.active,
  });

  final BattleState battle;
  final int side;
  final ({int side, int index})? active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (side == 0 ? colors.primary : colors.secondary)
              .withValues(alpha: active?.side == side ? 0.8 : 0.25),
          width: active?.side == side ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.shield_rounded,
                size: 16,
                color: side == 0 ? colors.primary : colors.secondary,
              ),
              const SizedBox(width: 5),
              Text(
                'PLAYER ${side + 1}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          for (var index = 0; index < battle.teams[side].length; index++)
            _FighterBar(
              fighter: battle.teams[side][index],
              isActive: active?.side == side && active?.index == index,
            ),
        ],
      ),
    );
  }
}

class _FighterBar extends StatelessWidget {
  const _FighterBar({required this.fighter, required this.isActive});

  final Fighter fighter;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final c = fighter.character;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Opacity(
        opacity: fighter.isAlive ? 1 : 0.4,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(
            color: isActive
                ? colors.primary.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(color: colors.primary.withValues(alpha: 0.6))
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      fighter.isAlive
                          ? '${c.element.symbol} ${c.name}  ${fighter.hp}/${c.maxHp}'
                          : '${c.element.symbol} ${c.name}  KO',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                runSpacing: 3,
                children: [
                  for (final status in fighterStatusEffectLabels(fighter))
                    _StatusTag(
                      icon: status.startsWith('STUN')
                          ? Icons.flash_off_rounded
                          : status.startsWith('GUARD')
                              ? Icons.shield_rounded
                              : Icons.hourglass_bottom_rounded,
                      label: status,
                      color: status.startsWith('STUN')
                          ? Colors.purpleAccent
                          : status.startsWith('GUARD')
                              ? Colors.lightBlueAccent
                              : colors.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (fighter.hp / c.maxHp).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: colors.surfaceContainerHighest,
                  color: fighter.hp / c.maxHp <= 0.25
                      ? Colors.redAccent
                      : fighter.hp / c.maxHp <= 0.5
                          ? Colors.amber
                          : Colors.lightGreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String turnQueueEntryLabel(BattleState battle, int position) {
  if (position < 0 || position >= battle.turnOrder.length) return '';
  final slot = battle.turnOrder[position];
  final fighter = battle.teams[slot.side][slot.index];
  return 'P${slot.side + 1} ${fighter.character.name}';
}

class _TurnQueue extends StatelessWidget {
  const _TurnQueue({required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final order = battle.turnOrder;
    if (order.isEmpty) return const SizedBox.shrink();
    final active = order.first;
    final activeFighter = battle.teams[active.side][active.index];
    final upcoming = order.skip(1).take(3).toList();
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10, left: 4, right: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ACTING NOW', style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colors.primary, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.bolt_rounded, color: colors.primary, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(
              'PLAYER ${active.side + 1}  •  ${activeFighter.character.name}',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
            )),
            Text('SPD ${activeFighter.character.speed}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
          ]),
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text('UP NEXT', style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var i = 0; i < upcoming.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '${i + 1}. ${turnQueueEntryLabel(battle, i + 1)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ],
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _Choosing extends StatefulWidget {
  const _Choosing({
    super.key,
    required this.battle,
    required this.side,
    required this.fighterIndex,
    required this.onConfirm,
  });

  final BattleState battle;
  final int side;
  final int fighterIndex;
  final ValueChanged<BattleAction> onConfirm;

  @override
  State<_Choosing> createState() => _ChoosingState();
}

class _ChoosingState extends State<_Choosing> {
  ActionType? _type;
  int? _target;

  BattleState get _battle => widget.battle;
  Fighter get _fighter => _battle.teams[widget.side][widget.fighterIndex];

  void _pick(ActionType type) {
    final kind = _battle.targetKind(widget.side, widget.fighterIndex, type);
    final targetSide = kind == TargetKind.ally ? widget.side : 1 - widget.side;
    setState(() {
      _type = type;
      _target = kind == TargetKind.none
          ? null
          : _battle.livingIndices(targetSide).first;
    });
  }

  void _confirm() => widget.onConfirm(BattleAction(_type!, target: _target));

  String _abilityHint(Role role) => switch (role) {
        Role.tank => 'Protect your whole team until the round ends.',
        Role.damage => 'Deal double damage to one enemy.',
        Role.support => 'Restore up to ${BattleState.mendAmount} HP to an ally.',
        Role.controller => 'Stun an enemy and make it lose its next turn.',
      };

  String _actionHint(ActionType type) => switch (type) {
    ActionType.attack =>
      "Deal damage using your monster's attack and element.",
    ActionType.defend =>
      'Halve incoming damage through the rest of the round.',
    ActionType.ability => _abilityHint(_fighter.character.role),
  };

  @override
  Widget build(BuildContext context) {
    final fighter = _fighter;
    final kind = _type == null
        ? TargetKind.none
        : _battle.targetKind(widget.side, widget.fighterIndex, _type!);
    final targetSide = kind == TargetKind.ally ? widget.side : 1 - widget.side;
    final targets = kind == TargetKind.none
        ? <int>[]
        : _battle.livingIndices(targetSide);
    final colors = Theme.of(context).colorScheme;
    final isAbility = _type == ActionType.ability;
    final powerStrike = isAbility && fighter.character.role == Role.damage;
    final preview = kind == TargetKind.enemy &&
            _target != null &&
            (_type == ActionType.attack || powerStrike)
        ? _battle.previewDamage(
            side: widget.side,
            index: widget.fighterIndex,
            target: _target!,
            powerStrike: powerStrike,
          )
        : null;
    final healingPreview =
        kind == TargetKind.ally && isAbility && _target != null
            ? _battle.previewHealing(side: widget.side, target: _target!)
            : null;
    final matchup = kind == TargetKind.enemy && _target != null
        ? fighter.character.element.matchupAgainst(
            _battle.teams[targetSide][_target!].character.element,
          )
        : null;
    final matchupLabel = switch (matchup) {
      ElementalMatchup.strong => 'SUPER EFFECTIVE',
      ElementalMatchup.weak => 'RESISTED',
      ElementalMatchup.neutral => 'NEUTRAL MATCHUP',
      null => '',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'PLAYER ${widget.side + 1}  •  YOUR TURN',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Card(
              key: ValueKey(fighter.character.id),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CharacterPortrait(
                      character: fighter.character,
                      size: 78,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fighter.character.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            '${fighter.character.element.symbol} '
                            '${fighter.character.element.label} '
                            '• ${fighter.character.role.name.toUpperCase()}',
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${fighter.hp}/${fighter.character.maxHp} HP'
                            '  •  Speed ${fighter.character.speed}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text('CHOOSE AN ACTION', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in ActionType.values)
                ChoiceChip(
                  avatar: Icon(
                    switch (option) {
                      ActionType.attack => Icons.flash_on_rounded,
                      ActionType.defend => Icons.shield_rounded,
                      ActionType.ability => Icons.auto_awesome_rounded,
                    },
                    size: 18,
                  ),
                  label: Text(_optionLabel(option, fighter)),
                  selected: _type == option,
                  onSelected: option == ActionType.ability &&
                          !_battle.canUseAbility(
                            widget.side,
                            widget.fighterIndex,
                          )
                      ? null
                      : (_) => _pick(option),
                ),
            ],
          ),
          if (isAbility) ...[
            const SizedBox(height: 8),
            Text(
              _abilityHint(fighter.character.role),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ] else if (_type != null) ...[
            const SizedBox(height: 8),
            Text(
              _actionHint(_type!),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
          if (kind != TargetKind.none) ...[
            const SizedBox(height: 16),
            Text(
              kind == TargetKind.ally ? 'CHOOSE AN ALLY' : 'CHOOSE AN ENEMY',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in targets)
                  ChoiceChip(
                    label: Text(
                      '${_battle.teams[targetSide][i].character.element.symbol} '
                      '${_battle.teams[targetSide][i].character.name} '
                      '· ${_battle.teams[targetSide][i].hp} HP',
                    ),
                    selected: _target == i,
                    onSelected: (_) => setState(() => _target = i),
                  ),
              ],
            ),
          ],
          if (kind == TargetKind.enemy && _target != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$matchupLabel'
                '${preview == null ? '' : '  •  ${damagePreviewSummary(damage: preview, targetHp: _battle.teams[targetSide][_target!].hp)}'}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ],
          if (healingPreview != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                healingPreview == 0
                    ? 'This ally is already at full HP.'
                    : 'Estimated healing: $healingPreview HP',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _type != null &&
                    (kind == TargetKind.none || _target != null)
                ? _confirm
                : null,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Confirm action'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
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
    required this.eventLog,
    required this.onNext,
  });

  final BattleState before;
  final BattleState battle;
  final List<BattleEvent> events;
  final List<BattleEvent> eventLog;
  final VoidCallback onNext;

  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  bool _done = false;
  BattleEvent? _currentEvent;

  // Created once per action (thanks to the key) so a rebuild never restarts it.
  late final BattleArena _arena = BattleArena(
    before: widget.before,
    events: widget.events,
    onEvent: (event) {
      if (mounted) setState(() => _currentEvent = event);
    },
    onFinished: () {
      if (mounted) setState(() => _done = true);
    },
  );

  Color _eventColor(BuildContext context, BattleEvent? event) {
    if (event == null) return Theme.of(context).colorScheme.primary;
    if (event.matchup == ElementalMatchup.strong) return Colors.amber;
    if (event.matchup == ElementalMatchup.weak) return Colors.lightBlueAccent;
    return switch (event.type) {
      BattleEventType.mend => Colors.lightGreenAccent,
      BattleEventType.stun || BattleEventType.stunned => Colors.purpleAccent,
      BattleEventType.knockedOut => Colors.redAccent,
      BattleEventType.defend || BattleEventType.shieldWall => Colors.lightBlueAccent,
      _ => Theme.of(context).colorScheme.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: GameWidget(game: _arena)),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Container(
            key: ValueKey(_currentEvent),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _eventColor(context, _currentEvent).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _eventColor(context, _currentEvent).withValues(alpha: 0.55),
              ),
            ),
            child: Text(
              _currentEvent == null
                  ? 'THE ARENA AWAKENS'
                  : describeEvent(_currentEvent!, widget.battle),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: _eventColor(context, _currentEvent),
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // The complete match-to-date log remains available beneath the live narration.
        SizedBox(
          height: 72,
          child: ListView(
            children: [
              for (final e in widget.eventLog)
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
          child: Text(!_done ? 'Skip' : widget.battle.isOver ? 'See result' : 'Next turn'),
        ),
      ],
    );
  }
}

class _FinalTeamSummary extends StatelessWidget {
  const _FinalTeamSummary({required this.battle, required this.eventLog});

  final BattleState battle;
  final List<BattleEvent> eventLog;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final playerOneDamage = BattlePerformance.damageDealt(eventLog, 0);
    final playerTwoDamage = BattlePerformance.damageDealt(eventLog, 1);
    final playerOneHealing = BattlePerformance.healingDone(eventLog, 0);
    final playerTwoHealing = BattlePerformance.healingDone(eventLog, 1);
    final mvp = BattlePerformance.topDamageDealer(eventLog);
    final rounds = battle.round > BattleState.maxRounds
        ? BattleState.maxRounds
        : battle.round;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('FINAL BATTLE RECAP',
              style: text.labelLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 8),
          Text('Battle length: $rounds rounds', style: text.bodySmall),
          const SizedBox(height: 10),
          for (var side = 0; side < 2; side++) ...[
            if (side > 0) const SizedBox(height: 8),
            Builder(builder: (context) {
              final survivingNames = battle.teams[side]
                  .where((fighter) => fighter.isAlive)
                  .map((fighter) => fighter.character.name)
                  .join(' · ');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PLAYER ${side + 1}  •  ${battle.totalHp(side)} HP remaining',
                    style: text.labelMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    survivingNames.isEmpty ? 'No monsters remaining' : survivingNames,
                    style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Damage dealt: ${side == 0 ? playerOneDamage : playerTwoDamage}  •  Healing: ${side == 0 ? playerOneHealing : playerTwoHealing}',
                    style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < battle.teams[side].length; i++)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Text(
                        '${battle.teams[side][i].character.name}: '
                        '${BattlePerformance.fighterDamage(eventLog, side: side, index: i)} damage'
                        ' • ${BattlePerformance.fighterHealing(eventLog, side: side, index: i)} healing',
                        style: text.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              );
            }),
          ],
          const SizedBox(height: 12),
          Text(
            mvp == null
                ? 'MVP: No damage dealt'
                : 'MVP: P${mvp.side + 1} ${battle.teams[mvp.side][mvp.index].character.name} • ${mvp.amount} damage',
            style: text.labelLarge?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _Over extends StatelessWidget {
  const _Over({required this.battle, required this.winner, required this.eventLog, required this.onRematch, required this.onBack});

  final BattleState battle;
  final int? winner;
  final List<BattleEvent> eventLog;
  final VoidCallback onRematch;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final w = winner;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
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
            const SizedBox(height: 18),
            _FinalTeamSummary(battle: battle, eventLog: eventLog),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRematch,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Rematch with same teams'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.home_rounded),
                label: const Text('Back to menu'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
