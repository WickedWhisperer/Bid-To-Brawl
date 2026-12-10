import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/domain/character.dart';
import 'package:bid_to_brawl/features/auction/team_synergy_summary.dart';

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

const support = Character(
  id: 'support',
  name: 'Solace',
  role: Role.support,
  maxHp: 90,
  attack: 8,
  defense: 7,
  speed: 6,
  baseValue: 30,
);

void main() {
  testWidgets('shows combined bonuses from every active synergy', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TeamSynergySummary(team: [tank, damage, support]),
        ),
      ),
    );

    expect(find.text('+10 HP  •  +2 ATK'), findsOneWidget);
    expect(find.text('Applied to every monster on this team.'), findsOneWidget);
  });

  testWidgets('explains when a team has no stat bonuses', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TeamSynergySummary(team: [tank]))),
    );

    expect(find.text('No stat bonuses active'), findsOneWidget);
  });
}
