import 'dart:math';

import 'character.dart';

/// What a fighter can choose to do in a round.
enum ActionType { attack, defend, ability }

/// Who an action needs as its target.
enum TargetKind { none, enemy, ally }

/// One fighter's choice for a round.
///
/// [target] is an index into the enemy team, or into your own team for a
/// support's Mend. Defend and a tank's Shield Wall need no target.
class BattleAction {
  const BattleAction(this.type, {this.target});

  final ActionType type;
  final int? target;
}

/// Things that happened during a round, in order. The battle animation will
/// play these back one by one.
enum BattleEventType {
  attack,
  powerStrike,
  mend,
  stun,
  stunned,
  defend,
  shieldWall,
  knockedOut,
}

class BattleEvent {
  const BattleEvent({
    required this.type,
    required this.actorSide,
    required this.actorIndex,
    this.targetSide,
    this.targetIndex,
    this.amount = 0,
  });

  final BattleEventType type;
  final int actorSide;
  final int actorIndex;
  final int? targetSide;
  final int? targetIndex;

  /// Damage dealt or HP healed.
  final int amount;
}

/// A character during a battle: the fixed stats plus what changes.
class Fighter {
  const Fighter({required this.character, required this.hp, this.cooldown = 0});

  final Character character;
  final int hp;

  /// Rounds until the ability can be used again.
  final int cooldown;

  bool get isAlive => hp > 0;
}

/// The new state plus what happened to get there.
class RoundResult {
  const RoundResult(this.state, this.events);

  final BattleState state;
  final List<BattleEvent> events;
}

/// A snapshot of the battle. Never edited: [resolveRound] returns a new one.
class BattleState {
  const BattleState._({required this.teams, required this.round});

  static const maxRounds = 20;
  static const abilityCooldown = 2;
  static const mendAmount = 25;

  factory BattleState.start(List<Character> first, List<Character> second) {
    if (first.isEmpty || first.length != second.length) {
      throw ArgumentError('Both teams need the same number of characters.');
    }
    return BattleState._(
      teams: [
        [for (final c in first) Fighter(character: c, hp: c.maxHp)],
        [for (final c in second) Fighter(character: c, hp: c.maxHp)],
      ],
      round: 1,
    );
  }

  final List<List<Fighter>> teams;
  final int round;

  bool teamAlive(int side) => teams[side].any((f) => f.isAlive);

  int totalHp(int side) => teams[side].fold(0, (sum, f) => sum + f.hp);

  bool get isOver => !teamAlive(0) || !teamAlive(1) || round > maxRounds;

  /// 0 or 1, or null while the battle is running or if it ended in a draw.
  int? get winner {
    if (!isOver) return null;
    final hp0 = totalHp(0);
    final hp1 = totalHp(1);
    if (hp0 == hp1) return null;
    return hp0 > hp1 ? 0 : 1;
  }

  List<int> livingIndices(int side) => [
    for (var i = 0; i < teams[side].length; i++)
      if (teams[side][i].isAlive) i,
  ];

  bool canUseAbility(int side, int index) =>
      teams[side][index].isAlive && teams[side][index].cooldown == 0;

  /// Who the given action needs as a target for the fighter at [index].
  TargetKind targetKind(int side, int index, ActionType type) {
    if (type == ActionType.attack) return TargetKind.enemy;
    if (type == ActionType.defend) return TargetKind.none;
    return switch (teams[side][index].character.role) {
      Role.tank => TargetKind.none, // Shield Wall
      Role.damage || Role.controller => TargetKind.enemy,
      Role.support => TargetKind.ally,
    };
  }

  /// Plays one round. [actions] has one list per side, one entry per fighter.
  /// Entries for knocked-out fighters are ignored (use null).
  RoundResult resolveRound(List<List<BattleAction?>> actions) {
    if (isOver) throw StateError('The battle is already over.');
    if (actions.length != 2) throw ArgumentError('Need one list per side.');
    for (var side = 0; side < 2; side++) {
      _validate(side, actions[side]);
    }

    // Working copies for this round. The old state is never changed.
    final hp = [
      for (final team in teams) [for (final f in team) f.hp],
    ];
    final usedAbility = [
      for (final team in teams) List<bool>.filled(team.length, false),
    ];
    final guarded = [
      for (final team in teams) List<bool>.filled(team.length, false),
    ];
    final stunned = [
      for (final team in teams) List<bool>.filled(team.length, false),
    ];
    final events = <BattleEvent>[];

    // The wanted target if it is still standing, otherwise the first
    // living enemy, otherwise null.
    int? pickEnemy(int enemy, int? wanted) {
      if (wanted != null && hp[enemy][wanted] > 0) return wanted;
      for (var j = 0; j < hp[enemy].length; j++) {
        if (hp[enemy][j] > 0) return j;
      }
      return null;
    }

    void hit(
      int side,
      int i,
      int enemy,
      int target,
      int multiplier,
      BattleEventType type,
    ) {
      final attacker = teams[side][i].character;
      final defender = teams[enemy][target].character;
      var damage = max(1, attacker.attack * 2 - defender.defense) * multiplier;
      if (guarded[enemy][target]) damage = max(1, damage ~/ 2);
      hp[enemy][target] = max(0, hp[enemy][target] - damage);
      events.add(
        BattleEvent(
          type: type,
          actorSide: side,
          actorIndex: i,
          targetSide: enemy,
          targetIndex: target,
          amount: damage,
        ),
      );
      if (hp[enemy][target] == 0) {
        events.add(
          BattleEvent(
            type: BattleEventType.knockedOut,
            actorSide: enemy,
            actorIndex: target,
          ),
        );
      }
    }

    // 1. Stances take effect before anyone moves.
    for (var side = 0; side < 2; side++) {
      for (var i = 0; i < teams[side].length; i++) {
        final fighter = teams[side][i];
        final action = actions[side][i];
        if (!fighter.isAlive || action == null) continue;

        if (action.type == ActionType.defend) {
          guarded[side][i] = true;
          events.add(
            BattleEvent(
              type: BattleEventType.defend,
              actorSide: side,
              actorIndex: i,
            ),
          );
        } else if (action.type == ActionType.ability &&
            fighter.character.role == Role.tank) {
          usedAbility[side][i] = true;
          for (var j = 0; j < teams[side].length; j++) {
            if (teams[side][j].isAlive) guarded[side][j] = true;
          }
          events.add(
            BattleEvent(
              type: BattleEventType.shieldWall,
              actorSide: side,
              actorIndex: i,
            ),
          );
        }
      }
    }

    // 2. Work out who acts, fastest first.
    final order = <({int side, int index})>[];
    for (var side = 0; side < 2; side++) {
      for (var i = 0; i < teams[side].length; i++) {
        if (teams[side][i].isAlive && actions[side][i] != null) {
          order.add((side: side, index: i));
        }
      }
    }
    order.sort((a, b) {
      final speedA = teams[a.side][a.index].character.speed;
      final speedB = teams[b.side][b.index].character.speed;
      if (speedA != speedB) return speedB.compareTo(speedA);
      // Equal speed: the side that goes first alternates every round.
      final tieA = (a.side + round) % 2;
      final tieB = (b.side + round) % 2;
      if (tieA != tieB) return tieA.compareTo(tieB);
      return a.index.compareTo(b.index);
    });

    // 3. Everyone acts in turn.
    for (final slot in order) {
      final side = slot.side;
      final i = slot.index;
      final enemy = 1 - side;

      if (hp[side][i] <= 0) continue; // knocked out earlier this round
      if (stunned[side][i]) {
        events.add(
          BattleEvent(
            type: BattleEventType.stunned,
            actorSide: side,
            actorIndex: i,
          ),
        );
        continue;
      }

      final action = actions[side][i]!;
      switch (action.type) {
        case ActionType.defend:
          break; // already handled in step 1
        case ActionType.attack:
          final attackTarget = pickEnemy(enemy, action.target);
          if (attackTarget != null) {
            hit(side, i, enemy, attackTarget, 1, BattleEventType.attack);
          }
        case ActionType.ability:
          switch (teams[side][i].character.role) {
            case Role.tank:
              break; // Shield Wall was handled in step 1
            case Role.damage:
              usedAbility[side][i] = true;
              final strikeTarget = pickEnemy(enemy, action.target);
              if (strikeTarget != null) {
                hit(
                  side,
                  i,
                  enemy,
                  strikeTarget,
                  2,
                  BattleEventType.powerStrike,
                );
              }
            case Role.support:
              usedAbility[side][i] = true;
              final ally = action.target!;
              if (hp[side][ally] > 0) {
                final maxHp = teams[side][ally].character.maxHp;
                final healed = min(mendAmount, maxHp - hp[side][ally]);
                hp[side][ally] += healed;
                events.add(
                  BattleEvent(
                    type: BattleEventType.mend,
                    actorSide: side,
                    actorIndex: i,
                    targetSide: side,
                    targetIndex: ally,
                    amount: healed,
                  ),
                );
              }
            case Role.controller:
              usedAbility[side][i] = true;
              final stunTarget = pickEnemy(enemy, action.target);
              if (stunTarget != null) {
                stunned[enemy][stunTarget] = true;
                events.add(
                  BattleEvent(
                    type: BattleEventType.stun,
                    actorSide: side,
                    actorIndex: i,
                    targetSide: enemy,
                    targetIndex: stunTarget,
                  ),
                );
              }
          }
      }
    }

    // 4. Build the new state: new HP, cooldowns tick down.
    final newTeams = [
      for (var side = 0; side < 2; side++)
        [
          for (var i = 0; i < teams[side].length; i++)
            Fighter(
              character: teams[side][i].character,
              hp: hp[side][i],
              cooldown: usedAbility[side][i]
                  ? abilityCooldown
                  : max(0, teams[side][i].cooldown - 1),
            ),
        ],
    ];
    return RoundResult(
      BattleState._(teams: newTeams, round: round + 1),
      events,
    );
  }

  void _validate(int side, List<BattleAction?> actions) {
    final team = teams[side];
    final enemyTeam = teams[1 - side];
    if (actions.length != team.length) {
      throw ArgumentError('Side $side needs ${team.length} actions.');
    }
    for (var i = 0; i < team.length; i++) {
      final fighter = team[i];
      if (!fighter.isAlive) continue;

      final action = actions[i];
      if (action == null) {
        throw ArgumentError('Side $side fighter $i needs an action.');
      }
      final name = fighter.character.name;
      if (action.type == ActionType.ability && fighter.cooldown > 0) {
        throw ArgumentError(
          '$name cannot use its ability for ${fighter.cooldown} more round(s).',
        );
      }

      final kind = targetKind(side, i, action.type);
      if (kind != TargetKind.none) {
        final candidates = kind == TargetKind.ally ? team : enemyTeam;
        final target = action.target;
        if (target == null ||
            target < 0 ||
            target >= candidates.length ||
            !candidates[target].isAlive) {
          throw ArgumentError('$name has no valid target.');
        }
      }
    }
  }
}
