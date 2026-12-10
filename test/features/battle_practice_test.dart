import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bid_to_brawl/features/battle/battle_practice_screen.dart';

void main() {
  testWidgets('practice lets the player choose a monster and take an action', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BattlePracticeScreen()));

    expect(find.text('PRACTICE MATCHUP'), findsOneWidget);
    expect(find.text('Attack'), findsOneWidget);
    expect(find.text('Defend'), findsOneWidget);

    await tester.tap(find.text('Attack'));
    await tester.pumpAndSettle();

    expect(find.textContaining('damage'), findsOneWidget);
  });

  testWidgets('practice ability changes with the selected monster role', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BattlePracticeScreen()));

    await tester.tap(find.text('Solace'));
    await tester.pumpAndSettle();

    expect(find.text('Mend'), findsOneWidget);
  });
}
