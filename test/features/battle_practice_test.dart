import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bid_to_brawl/features/battle/battle_practice_screen.dart';

void main() {
  testWidgets('practice lets the player choose a monster and take an action', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BattlePracticeScreen()));

    expect(find.text('PRACTICE MATCHUP'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Attack'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Attack'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('damage'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('damage'), findsOneWidget);
  });

  testWidgets('practice ability changes with the selected monster role', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BattlePracticeScreen()));

    await tester.scrollUntilVisible(
      find.text('Solace'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Solace'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Mend'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Mend'), findsOneWidget);
  });
}
