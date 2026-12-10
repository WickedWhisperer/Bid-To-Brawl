import 'package:flutter_test/flutter_test.dart';
import 'package:bid_to_brawl/domain/battle.dart';
import 'package:bid_to_brawl/domain/character.dart';
import 'package:bid_to_brawl/features/battle/battle_screen.dart';

Character hero(
  String id, {
  Role role = Role.damage,
  int hp = 100,
  int attack = 10,
  int defense = 5,
  int speed = 5,
  Element element = Element.arcane,
}) => Character(
  id: id,
  name: id,
  role: role,
  maxHp: hp,
  attack: attack,
  defense: defense,
  speed: speed,
  baseValue: 10,
  element: element,
);

BattleAction attack(int target) =>
    BattleAction(ActionType.attack, target: target);
BattleAction ability(int target) =>
    BattleAction(ActionType.ability, target: target);
const defend = BattleAction(ActionType.defend);
const shieldWall = BattleAction(ActionType.ability);

List<Character> team(String prefix) => [
  hero('${prefix}0'),
  hero('${prefix}1'),
  hero('${prefix}2'),
];

BattleState newBattle() => BattleState.start(team('a'), team('b'));

List<BattleAction?> allDefend() => [defend, defend, defend];

void main() {
  elementalMatchupTests();
  test('turn timeline labels the active fighter and upcoming fighters', () {
    final state = BattleState.start(
      [hero('fast', speed: 10), hero('slow', speed: 1)],
      [hero('middle', speed: 5), hero('last', speed: 0)],
    );
    expect(turnQueueEntryLabel(state, 0), contains('fast'));
    expect(turnQueueEntryLabel(state, 1), contains('middle'));
    expect(turnQueueEntryLabel(state, 4), isEmpty);
  });

  test('battle snapshots protect nested teams, turn order, and events', () {
    final state = newBattle();
    expect(() => state.teams.add([]), throwsUnsupportedError);
    expect(() => state.teams[0].removeAt(0), throwsUnsupportedError);
    expect(() => state.turnOrder.clear(), throwsUnsupportedError);

    final active = state.activeTurn!;
    final result = state.resolveTurn(defend);
    expect(() => result.events.add(const BattleEvent(
      type: BattleEventType.attack,
      actorSide: 0,
      actorIndex: 0,
    )), throwsUnsupportedError);
    expect(state.teams[0][0].hp, 100);
    expect(result.state.teams[active.side][active.index].guarded, true);
  });

  test('an attack deals attack x 2 minus defense', () {
    final r = newBattle().resolveRound([
      [attack(0), defend, defend],
      [attack(1), attack(1), attack(1)],
    ]);
    expect(r.state.teams[1][0].hp, 85); // 10 * 2 - 5 = 15
  });

  test('defending halves the damage taken', () {
    final r = newBattle().resolveRound([
      [attack(0), defend, defend],
      [defend, attack(1), attack(1)],
    ]);
    expect(r.state.teams[1][0].hp, 93); // 15 ~/ 2 = 7
  });

  test('a faster fighter can knock out a slower one before it acts', () {
    final state = BattleState.start(
      [hero('a0', speed: 9), hero('a1'), hero('a2')],
      [hero('b0', hp: 10), hero('b1'), hero('b2')],
    );
    final r = state.resolveRound([
      [attack(0), defend, defend],
      [attack(1), defend, defend],
    ]);
    expect(r.state.teams[1][0].hp, 0);
    expect(r.state.teams[0][1].hp, 100); // b0 never got to attack
    expect(
      r.events.any(
        (e) =>
            e.type == BattleEventType.knockedOut &&
            e.actorSide == 1 &&
            e.actorIndex == 0,
      ),
      true,
    );
  });

  test('stun makes a slower target skip its action', () {
    final state = BattleState.start([
      hero('a0', role: Role.controller, speed: 9),
      hero('a1'),
      hero('a2'),
    ], team('b'));
    final r = state.resolveRound([
      [ability(0), defend, defend],
      [attack(1), defend, defend],
    ]);
    expect(r.state.teams[0][1].hp, 100); // stunned b0 skipped its attack
    expect(r.events.any((e) => e.type == BattleEventType.stunned), true);
    expect(r.state.teams[0][0].cooldown, BattleState.abilityCooldown);
  });

  test('abilities have a cooldown that ticks down', () {
    var s = BattleState.start([
      hero('a0', role: Role.controller),
      hero('a1'),
      hero('a2'),
    ], team('b'));
    s = s.resolveRound([
      [ability(0), defend, defend],
      allDefend(),
    ]).state;
    expect(s.canUseAbility(0, 0), false);
    expect(
      () => s.resolveRound([
        [ability(0), defend, defend],
        allDefend(),
      ]),
      throwsArgumentError,
    );

    s = s.resolveRound([allDefend(), allDefend()]).state;
    expect(s.teams[0][0].cooldown, 1);
    s = s.resolveRound([allDefend(), allDefend()]).state;
    expect(s.canUseAbility(0, 0), true);
  });

  test('mend heals an ally but never above max HP', () {
    final state = BattleState.start(
      [hero('a0'), hero('a1', role: Role.support, speed: 1), hero('a2')],
      [hero('b0', speed: 9), hero('b1'), hero('b2')],
    );
    final r = state.resolveRound([
      [defend, ability(0), defend],
      [attack(0), defend, defend],
    ]);
    // b0 hits a0 for 7 (defending), then Mend heals up to the max of 100.
    expect(r.state.teams[0][0].hp, 100);
    expect(r.state.teams[0][1].cooldown, BattleState.abilityCooldown);
  });

  test('shield wall halves damage for the whole team', () {
    final state = BattleState.start([
      hero('a0', role: Role.tank),
      hero('a1'),
      hero('a2'),
    ], team('b'));
    final r = state.resolveRound([
      [shieldWall, attack(1), attack(1)],
      [attack(1), defend, defend],
    ]);
    expect(r.state.teams[0][1].hp, 93); // 15 ~/ 2 = 7
  });

  test('the battle ends when a team is wiped out', () {
    final state = BattleState.start(team('a'), [
      hero('b0', hp: 1),
      hero('b1', hp: 1),
      hero('b2', hp: 1),
    ]);
    final r = state.resolveRound([
      [attack(0), attack(1), attack(2)],
      allDefend(),
    ]);
    expect(r.state.isOver, true);
    expect(r.state.winner, 0);
    expect(
      () => r.state.resolveRound([allDefend(), allDefend()]),
      throwsStateError,
    );
  });

  test('the battle stops after the round limit and equal HP is a draw', () {
    var s = newBattle();
    while (!s.isOver) {
      s = s.resolveRound([allDefend(), allDefend()]).state;
    }
    expect(s.round, BattleState.maxRounds + 1);
    expect(s.winner, isNull);
  });

  test('every living fighter needs an action and a valid target', () {
    final s = newBattle();
    expect(
      () => s.resolveRound([
        [attack(0), defend, null],
        allDefend(),
      ]),
      throwsArgumentError,
    );
    expect(
      () => s.resolveRound([
        [attack(7), defend, defend],
        allDefend(),
      ]),
      throwsArgumentError,
    );
  });
  test('targetKind says who each action points at', () {
    final s = BattleState.start([
      hero('a0', role: Role.tank),
      hero('a1', role: Role.support),
      hero('a2', role: Role.controller),
    ], team('b'));
    expect(s.targetKind(0, 0, ActionType.attack), TargetKind.enemy);
    expect(s.targetKind(0, 0, ActionType.defend), TargetKind.none);
    expect(
      s.targetKind(0, 0, ActionType.ability),
      TargetKind.none,
    ); // Shield Wall
    expect(s.targetKind(0, 1, ActionType.ability), TargetKind.ally); // Mend
    expect(s.targetKind(0, 2, ActionType.ability), TargetKind.enemy); // Stun
  });

  test('individual turns follow speed and advance the round after all living fighters act', () {
    var state=BattleState.start([
      hero('a0',speed:9),hero('a1',speed:7),hero('a2',speed:5),
    ],[
      hero('b0',speed:8),hero('b1',speed:6),hero('b2',speed:4),
    ]);
    expect(state.activeTurn,(side:0,index:0));
    for(var i=0;i<5;i++) {
      state=state.resolveTurn(defend).state;
      expect(state.round,1);
    }
    state=state.resolveTurn(defend).state;
    expect(state.round,2);
    expect(state.turnId,6);
  });

  test('stun skips the target when its scheduled turn arrives', () {
    var state=BattleState.start([
      hero('a0',role:Role.controller,speed:10),hero('a1',speed:8),hero('a2',speed:7),
    ],[
      hero('b0',speed:1),hero('b1',speed:6),hero('b2',speed:5),
    ]);
    state=state.resolveTurn(ability(0)).state;
    expect(state.teams[1][0].stunned,true);
    while(state.activeTurn!.side!=1 || state.activeTurn!.index!=0) {
      state=state.resolveTurn(defend).state;
    }
    final skipped=state.resolveTurn(null);
    expect(skipped.events.any((e)=>e.type==BattleEventType.stunned),true);
    expect(skipped.state.teams[1][0].stunned,false);
  });

  test('ability cooldown ticks only on that monster own turn', () {
    var state=BattleState.start([
      hero('a0',role:Role.controller,speed:10),hero('a1',speed:8),hero('a2',speed:7),
    ],team('b'));
    state=state.resolveTurn(ability(0)).state;
    expect(state.teams[0][0].cooldown,2);
    for (var i = 0; i < 5; i++) {
      final active = state.activeTurn!;
      final fighter = state.teams[active.side][active.index];
      state = state.resolveTurn(fighter.stunned ? null : defend).state;
    }
    expect(state.teams[0][0].cooldown,2);
    state=state.resolveTurn(defend).state;
    expect(state.teams[0][0].cooldown,1);
  });

  test('damage preview matches normal and power strike damage', () {
    final state = BattleState.start(
      [hero('water', role: Role.damage, element: Element.water, speed: 9)],
      [hero('fire', element: Element.fire, speed: 1)],
    );

    final attackPreview = state.previewDamage(
      side: 0,
      index: 0,
      target: 0,
    );
    expect(attackPreview, 23);
    expect(state.resolveTurn(attack(0)).events.first.amount, attackPreview);

    final strikeState = BattleState.start(
      [hero('water', role: Role.damage, element: Element.water, speed: 9)],
      [hero('fire', element: Element.fire, speed: 1)],
    );
    final strikePreview = strikeState.previewDamage(
      side: 0,
      index: 0,
      target: 0,
      powerStrike: true,
    );
    expect(strikePreview, 46);
    expect(strikeState.resolveTurn(ability(0)).events.first.amount, strikePreview);
  });

  test('damage preview includes a target that has guarded this round', () {
    var state = BattleState.start(
      [hero('attacker', speed: 9)],
      [hero('defender', speed: 10)],
    );
    state = state.resolveTurn(defend).state;

    final preview = state.previewDamage(side: 0, index: 0, target: 0);
    final result = state.resolveTurn(attack(0));

    expect(preview, 7);
    expect(result.events.first.amount, preview);
  });

  test('healing preview matches the amount a support ability restores', () {
    var state = BattleState.start(
      [
        hero('healer', role: Role.support, speed: 8),
        hero('ally', speed: 7),
      ],
      [
        hero('enemy0', speed: 9),
        hero('enemy1', speed: 5),
      ],
    );
    state = state.resolveTurn(attack(1)).state;
    final preview = state.previewHealing(side: 0, target: 1);
    final result = state.resolveTurn(ability(1));

    expect(preview, 15);
    expect(result.events.first.amount, preview);
    expect(result.state.teams[0][1].hp, 100);
  });

  test('a knockout removes the fighter from the remaining turn queue', () {
    final state = BattleState.start(
      [hero('fast', speed: 10)],
      [hero('fragile', hp: 1, speed: 1)],
    );

    final result = state.resolveTurn(attack(0));

    expect(result.state.teams[1][0].hp, 0);
    expect(result.state.activeTurn, isNull);
    expect(result.state.isOver, true);
    expect(result.state.winner, 0);
    expect(
      result.events.any((event) => event.type == BattleEventType.knockedOut),
      true,
    );
  });

  test('equal-speed turn order alternates which side acts first', () {
    var state = BattleState.start(
      [hero('a0'), hero('a1')],
      [hero('b0'), hero('b1')],
    );

    expect(state.activeTurn, (side: 1, index: 0));
    for (var i = 0; i < 4; i++) {
      state = state.resolveTurn(defend).state;
    }

    expect(state.round, 2);
    expect(state.activeTurn, (side: 0, index: 0));
  });

  test('mending a full-health ally previews and reports zero healing', () {
    final state = BattleState.start(
      [
        hero('healer', role: Role.support, speed: 10),
        hero('healthy', speed: 1),
      ],
      [hero('enemy', speed: 5), hero('enemy2', speed: 4)],
    );

    expect(state.previewHealing(side: 0, target: 1), 0);
    final result = state.resolveTurn(ability(1));

    expect(result.events.single.type, BattleEventType.mend);
    expect(result.events.single.amount, 0);
    expect(result.state.teams[0][1].hp, 100);
  });

  test('a stunned fighter cannot submit an action instead of skipping', () {
    var state = BattleState.start(
      [hero('controller', role: Role.controller, speed: 10)],
      [hero('target', speed: 1)],
    );
    state = state.resolveTurn(ability(0)).state;

    expect(
      () => state.resolveTurn(defend),
      throwsArgumentError,
    );
    expect(state.teams[1][0].stunned, true);
  });


  test('battle performance totals damage and healing and identifies the MVP', () {
    final events = [
      const BattleEvent(
        type: BattleEventType.attack,
        actorSide: 0,
        actorIndex: 1,
        amount: 17,
      ),
      const BattleEvent(
        type: BattleEventType.powerStrike,
        actorSide: 1,
        actorIndex: 0,
        amount: 21,
      ),
      const BattleEvent(
        type: BattleEventType.mend,
        actorSide: 0,
        actorIndex: 2,
        amount: 12,
      ),
      const BattleEvent(
        type: BattleEventType.attack,
        actorSide: 0,
        actorIndex: 1,
        amount: 8,
      ),
      const BattleEvent(
        type: BattleEventType.knockedOut,
        actorSide: 1,
        actorIndex: 2,
      ),
    ];

    expect(BattlePerformance.damageDealt(events, 0), 25);
    expect(BattlePerformance.damageDealt(events, 1), 21);
    expect(BattlePerformance.healingDone(events, 0), 12);
    expect(BattlePerformance.healingDone(events, 1), 0);
    expect(BattlePerformance.fighterDamage(events, side: 0, index: 1), 25);
    expect(BattlePerformance.fighterDamage(events, side: 1, index: 0), 21);
    expect(BattlePerformance.fighterHealing(events, side: 0, index: 2), 12);
    expect(BattlePerformance.fighterHealing(events, side: 0, index: 1), 0);
    expect(
      BattlePerformance.topDamageDealer(events),
      (side: 0, index: 1, amount: 25),
    );
  });

  test('battle performance has no MVP when no damage was dealt', () {
    expect(
      BattlePerformance.topDamageDealer(const []),
      isNull,
    );
  });

}


void elementalMatchupTests() {
  test('strong elements deal 50 percent more damage in individual turns', () {
    final state = BattleState.start(
      [hero('water', element: Element.water, speed: 9)],
      [hero('fire', element: Element.fire, speed: 1)],
    );
    final result = state.resolveTurn(attack(0));
    expect(result.events.first.matchup, ElementalMatchup.strong);
    expect(result.events.first.amount, 23);
    expect(result.state.teams[1][0].hp, 77);
  });

  test('resisted elements deal 25 percent less damage in individual turns', () {
    final state = BattleState.start(
      [hero('fire', element: Element.fire, speed: 9)],
      [hero('water', element: Element.water, speed: 1)],
    );
    final result = state.resolveTurn(attack(0));
    expect(result.events.first.matchup, ElementalMatchup.weak);
    expect(result.events.first.amount, 11);
    expect(result.state.teams[1][0].hp, 89);
  });


  test('round and individual-turn attacks use the same elemental damage rules', () {
    final first = BattleState.start(
      [hero('water', element: Element.water, speed: 9)],
      [hero('fire', element: Element.fire, speed: 1)],
    );
    final turnDamage = first.resolveTurn(attack(0)).events.first.amount;

    final round = BattleState.start(
      [hero('water', element: Element.water, speed: 9)],
      [hero('fire', element: Element.fire, speed: 1)],
    );
    final roundDamage = round.resolveRound([
      [attack(0)],
      [attack(0)],
    ]).events.firstWhere((event) => event.type == BattleEventType.attack).amount;

    expect(roundDamage, turnDamage);
    expect(roundDamage, 23);
  });

  test('unrelated elements keep normal damage', () {
    final state = BattleState.start(
      [hero('earth', element: Element.earth, speed: 9)],
      [hero('fire', element: Element.fire, speed: 1)],
    );
    final result = state.resolveTurn(attack(0));
    expect(result.events.first.matchup, ElementalMatchup.neutral);
    expect(result.events.first.amount, 15);
  });
}

