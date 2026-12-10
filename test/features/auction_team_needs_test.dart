import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/domain/character.dart';
import 'package:bid_to_brawl/features/auction/auction_team_needs.dart';

const tank = Character(
  id: 'tank',
  name: 'Quarry',
  role: Role.tank,
  maxHp: 100,
  attack: 10,
  defense: 8,
  speed: 4,
  baseValue: 30,
);

const damage = Character(
  id: 'damage',
  name: 'Emberwolf',
  role: Role.damage,
  maxHp: 80,
  attack: 18,
  defense: 4,
  speed: 9,
  baseValue: 30,
);

void main() {
  testWidgets('shows missing roles for the current team', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AuctionTeamNeeds(team: [tank]))),
    );

    expect(find.text('TANK'), findsOneWidget);
    expect(find.text('Roles to consider: DAMAGE, SUPPORT, CONTROLLER'), findsOneWidget);
  });

  testWidgets('confirms when all roles are represented', (tester) async {
    const team = [
      tank,
      damage,
      Character(id: 'support', name: 'Solace', role: Role.support,
        maxHp: 90, attack: 8, defense: 7, speed: 6, baseValue: 30),
      Character(id: 'controller', name: 'Nightjar', role: Role.controller,
        maxHp: 75, attack: 12, defense: 5, speed: 10, baseValue: 30),
    ];

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AuctionTeamNeeds(team: team))),
    );

    expect(find.text('You have all four roles covered.'), findsOneWidget);
  });

  testWidgets('previews the synergy a candidate would unlock', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AuctionTeamNeeds(team: [tank], candidate: damage)),
      ),
    );

    expect(
      find.textContaining('If you win Emberwolf: Vanguard'),
      findsOneWidget,
    );
    expect(find.textContaining('+2 attack'), findsOneWidget);
  });

  testWidgets('shows active synergies and avoids duplicate unlock notices', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AuctionTeamNeeds(team: [tank, damage], candidate: damage)),
      ),
    );

    expect(find.textContaining('Active: Vanguard'), findsOneWidget);
    expect(find.textContaining('will not unlock a new synergy'), findsOneWidget);
  });
}
