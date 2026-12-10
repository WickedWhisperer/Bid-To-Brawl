import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bid_to_brawl/features/battle/battle_practice_screen.dart';

void main() {
  testWidgets('practice lets the player choose a monster and take an action', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BattlePracticeScreen()));

    expect(find.text('PRACTICE MATCHUP'), findsOneWidget);
    final attackButton = find.widgetWithText(FilledButton, 'Attack');
    await tester.ensureVisible(attackButton);
    await tester.pumpAndSettle();
    await tester.tap(attackButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('Attack dealt'), findsOneWidget);
  });

  testWidgets('practice ability changes with the selected monster role', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BattlePracticeScreen()));

    final solaceChip = find.widgetWithText(ChoiceChip, 'Solace');
    await tester.ensureVisible(solaceChip);
    await tester.pumpAndSettle();
    await tester.tap(solaceChip);
    await tester.pumpAndSettle();

    final mendButton = find.widgetWithText(OutlinedButton, 'Mend');
    await tester.ensureVisible(mendButton);
    await tester.pumpAndSettle();
    expect(mendButton, findsOneWidget);
  });
}
