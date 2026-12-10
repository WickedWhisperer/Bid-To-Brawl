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
    this.matchup = ElementalMatchup.neutral,
  });

  final BattleEventType type;
  final int actorSide;
  final int actorIndex;
  final int? targetSide;
  final int? targetIndex;

  /// Damage dealt or HP healed.
  final int amount;
  final ElementalMatchup matchup;
}

/// A character during a battle: the fixed stats plus what changes.
class Fighter {
  const Fighter({required this.character, required this.hp, this.cooldown = 0, this.stunned = false, this.guarded = false});

  final Character character;
  final int hp;

  /// Rounds until the ability can be used again.
  final int cooldown;
  final bool stunned;
  final bool guarded;

  bool get isAlive => hp > 0;
}

/// Match statistics derived from the battle event log.
class BattlePerformance {
  static bool _isDamageEvent(BattleEvent event) =>
      event.type == BattleEventType.attack ||
      event.type == BattleEventType.powerStrike;

  static int damageDealt(List<BattleEvent> events, int side) => events
      .where((event) => event.actorSide == side && _isDamageEvent(event))
      .fold(0, (total, event) => total + event.amount);

  static int healingDone(List<BattleEvent> events, int side) => events
      .where((event) =>
          event.actorSide == side && event.type == BattleEventType.mend)
      .fold(0, (total, event) => total + event.amount);

  static int fighterDamage(
    List<BattleEvent> events, {
    required int side,
    required int index,
  }) => events
      .where((event) =>
          event.actorSide == side &&
          event.actorIndex == index &&
          _isDamageEvent(event))
      .fold(0, (total, event) => total + event.amount);

  static int fighterHealing(
    List<BattleEvent> events, {
    required int side,
    required int index,
  }) => events
      .where((event) =>
          event.actorSide == side &&
          event.actorIndex == index &&
          event.type == BattleEventType.mend)
      .fold(0, (total, event) => total + event.amount);

  /// Returns the highest damage dealer; ties go to the first fighter in the log.
  static ({int side, int index, int amount})? topDamageDealer(
    List<BattleEvent> events,
  ) {
    final totals = <(int, int), int>{};
    for (final event in events) {
      if (_isDamageEvent(event)) {
        final key = (event.actorSide, event.actorIndex);
        totals[key] = (totals[key] ?? 0) + event.amount;
      }
    }
    if (totals.isEmpty) return null;
    final best = totals.entries.reduce(
      (current, next) => next.value > current.value ? next : current,
    );
    return (side: best.key.$1, index: best.key.$2, amount: best.value);
  }
}

/// The new state plus what happened to get there.
class RoundResult {
  RoundResult(this.state, List<BattleEvent> events)
    : events = List<BattleEvent>.unmodifiable(events);

  final BattleState state;
  final List<BattleEvent> events;
}

/// A snapshot of the battle. Never edited: [resolveRound] returns a new one.
class BattleState {
  BattleState._({
    required List<List<Fighter>> teams,
    required this.round,
    List<({int side, int index})> turnOrder = const [],
    this.turnId = 0,
  }) : teams = List<List<Fighter>>.unmodifiable(
         teams.map((team) => List<Fighter>.unmodifiable(team)),
       ),
       turnOrder = List<({int side, int index})>.unmodifiable(turnOrder);

  static const maxRounds = 20;
  static const abilityCooldown = 2;
  static const mendAmount = 25;

  factory BattleState.start(List<Character> first, List<Character> second) {
    if (first.isEmpty || first.length != second.length) {
      throw ArgumentError('Both teams need the same number of characters.');
    }
    final teams = [
        [for (final c in first) Fighter(character: c, hp: c.maxHp)],
        [for (final c in second) Fighter(character: c, hp: c.maxHp)],
      ];
    return BattleState._(teams: teams, round: 1, turnOrder: _makeOrder(teams, 1));
  }

  final List<List<Fighter>> teams;
  final int round;
  final List<({int side, int index})> turnOrder;
  final int turnId;

  static List<({int side, int index})> _makeOrder(List<List<Fighter>> teams, int round) {
    final order = <({int side, int index})>[];
    for (var side=0; side<2; side++) {
      for (var i=0; i<teams[side].length; i++) {
        if (teams[side][i].isAlive) order.add((side:side,index:i));
      }
    }
    order.sort((a,b) {
      final speed = teams[b.side][b.index].character.speed.compareTo(teams[a.side][a.index].character.speed);
      if (speed != 0) return speed;
      final tieA=(a.side+round)%2, tieB=(b.side+round)%2;
      return tieA != tieB ? tieA.compareTo(tieB) : a.index.compareTo(b.index);
    });
    return order;
  }

  ({int side, int index})? get activeTurn => turnOrder.isEmpty ? null : turnOrder.first;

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

  /// Estimates damage using the same rules as a resolved attack.
  int previewDamage({
    required int side,
    required int index,
    required int target,
    bool powerStrike = false,
  }) {
    final attacker = teams[side][index].character;
    final defender = teams[1 - side][target];
    return _calculateDamage(
      attacker,
      defender.character,
      defender.guarded,
      powerStrike ? 2 : 1,
    );
  }

  int previewHealing({required int side, required int target}) {
    final ally = teams[side][target];
    return min(mendAmount, ally.character.maxHp - ally.hp);
  }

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

  /// Resolves only the currently scheduled monster's action.
  RoundResult resolveTurn(BattleAction? action) {
    if (isOver || activeTurn == null) throw StateError('There is no active turn.');
    final slot = activeTurn!;
    final side = slot.side;
    final index = slot.index;
    final enemy = 1 - side;
    final actor=teams[side][index];
    if (!actor.isAlive) throw StateError('The active fighter is knocked out.');
    if (actor.stunned && action != null) throw ArgumentError('A stunned fighter must skip its turn.');
    if (!actor.stunned && action == null) throw ArgumentError('An action is required.');
    if (action != null) {
      if (action.type == ActionType.ability && actor.cooldown > 0) throw ArgumentError('Ability is on cooldown.');
      final kind=targetKind(side,index,action.type);
      if (kind != TargetKind.none) {
        final candidates=kind==TargetKind.ally ? teams[side] : teams[enemy];
        if (action.target==null || action.target!<0 || action.target!>=candidates.length || !candidates[action.target!].isAlive) throw ArgumentError('Invalid target.');
      }
    }
    final hp=[[for(final f in teams[0]) f.hp],[for(final f in teams[1]) f.hp]];
    final cooldown=[[for(final f in teams[0]) f.cooldown],[for(final f in teams[1]) f.cooldown]];
    final stunned=[[for(final f in teams[0]) f.stunned],[for(final f in teams[1]) f.stunned]];
    final guarded=[[for(final f in teams[0]) f.guarded],[for(final f in teams[1]) f.guarded]];
    final events=<BattleEvent>[];
    if (actor.stunned) {
      events.add(BattleEvent(type:BattleEventType.stunned,actorSide:side,actorIndex:index));
      stunned[side][index]=false;
    } else {
      final a=action!;
      int? target= a.target;
      if (a.type==ActionType.attack || (a.type==ActionType.ability && (actor.character.role==Role.damage || actor.character.role==Role.controller))) {
        final valid=teams[enemy].asMap().entries.where((e)=>hp[enemy][e.key]>0).map((e)=>e.key).toList();
        if (valid.isNotEmpty && !valid.contains(target)) target=valid.first;
      }
      switch(a.type) {
        case ActionType.defend:
          guarded[side][index]=true;
          events.add(BattleEvent(type:BattleEventType.defend,actorSide:side,actorIndex:index));
        case ActionType.attack:
          if(target!=null) _turnHit(side,index,enemy,target,1,BattleEventType.attack,hp,guarded,events);
        case ActionType.ability:
          cooldown[side][index]=abilityCooldown;
          switch(actor.character.role) {
            case Role.tank:
              for(var j=0;j<teams[side].length;j++) { if(hp[side][j]>0) guarded[side][j]=true; }
              events.add(BattleEvent(type:BattleEventType.shieldWall,actorSide:side,actorIndex:index));
            case Role.damage:
              if(target!=null) _turnHit(side,index,enemy,target,2,BattleEventType.powerStrike,hp,guarded,events);
            case Role.support:
              final ally=a.target!;
              final healed=min(mendAmount,teams[side][ally].character.maxHp-hp[side][ally]);
              hp[side][ally]+=healed;
              events.add(BattleEvent(type:BattleEventType.mend,actorSide:side,actorIndex:index,targetSide:side,targetIndex:ally,amount:healed));
            case Role.controller:
              if(target!=null) {
                stunned[enemy][target]=true;
                events.add(BattleEvent(type:BattleEventType.stun,actorSide:side,actorIndex:index,targetSide:enemy,targetIndex:target));
              }
          }
      }
    }
    if (cooldown[side][index]==actor.cooldown && actor.cooldown>0) cooldown[side][index]--;
    final nextTeams=[for(var s=0;s<2;s++) [for(var i=0;i<teams[s].length;i++) Fighter(character:teams[s][i].character,hp:hp[s][i],cooldown:cooldown[s][i],stunned:stunned[s][i],guarded:guarded[s][i])]];
    var remaining=turnOrder.skip(1).where((t)=>hp[t.side][t.index]>0).toList();
    var nextRound=round;
    if(remaining.isEmpty && hp[0].any((v)=>v>0) && hp[1].any((v)=>v>0)) {
      nextRound++;
      for(var s=0;s<2;s++) { for(var i=0;i<nextTeams[s].length;i++) { final f=nextTeams[s][i]; nextTeams[s][i]=Fighter(character:f.character,hp:f.hp,cooldown:f.cooldown,stunned:f.stunned,guarded:false); } }
      if(nextRound<=maxRounds) remaining=_makeOrder(nextTeams,nextRound);
    }
    return RoundResult(BattleState._(teams:nextTeams,round:nextRound,turnOrder:remaining,turnId:turnId+1),events);
  }

  void _turnHit(int side,int index,int enemy,int target,int multiplier,BattleEventType type,List<List<int>> hp,List<List<bool>> guarded,List<BattleEvent> events) {
    final attacker=teams[side][index].character, defender=teams[enemy][target].character;
    final matchup=attacker.element.matchupAgainst(defender.element);
    final damage=_calculateDamage(attacker,defender,guarded[enemy][target],multiplier);
    hp[enemy][target]=max(0,hp[enemy][target]-damage);
    events.add(BattleEvent(type:type,actorSide:side,actorIndex:index,targetSide:enemy,targetIndex:target,amount:damage,matchup:matchup));
    if(hp[enemy][target]==0) events.add(BattleEvent(type:BattleEventType.knockedOut,actorSide:enemy,actorIndex:target));
  }

  /// Plays a complete simultaneous-choice round.
  ///
  /// Kept for compatibility with round-based callers and domain tests. The
  /// live game uses [resolveTurn]; both paths share [_calculateDamage] so
  /// elemental, defense, and multiplier rules cannot drift apart.
  /// [actions] has one list per side, one entry per fighter. Entries for
  /// knocked-out fighters are ignored (use null).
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
      final matchup = attacker.element.matchupAgainst(defender.element);
      final damage = _calculateDamage(
        attacker,
        defender,
        guarded[enemy][target],
        multiplier,
      );
      hp[enemy][target] = max(0, hp[enemy][target] - damage);
      events.add(
        BattleEvent(
          type: type,
          actorSide: side,
          actorIndex: i,
          targetSide: enemy,
          targetIndex: target,
          amount: damage,
          matchup: matchup,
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


int _calculateDamage(
  Character attacker,
  Character defender,
  bool guarded,
  int multiplier,
) {
  final baseDamage = max(1, attacker.attack * 2 - defender.defense);
  final matchedDamage = _applyMatchup(
    baseDamage,
    attacker.element.matchupAgainst(defender.element),
  );
  final damage = matchedDamage * multiplier;
  return guarded ? max(1, damage ~/ 2) : damage;
}

int _applyMatchup(int baseDamage, ElementalMatchup matchup) => switch (matchup) {
  ElementalMatchup.strong => (baseDamage * 1.5).round(),
  ElementalMatchup.weak => (baseDamage * 0.75).round(),
  ElementalMatchup.neutral => baseDamage,
};
