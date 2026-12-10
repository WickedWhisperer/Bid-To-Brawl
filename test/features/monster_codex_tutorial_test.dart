import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/features/codex/monster_codex_screen.dart';
import 'package:bid_to_brawl/features/tutorial/tutorial_screen.dart';

void main() {
  testWidgets('Monster Codex lists the launch roster and signature moves', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MonsterCodexScreen()),
    );

    expect(find.text('ARENA CHAMPIONS'), findsOneWidget);
    expect(find.text('Tidebreaker'), findsOneWidget);
    expect(find.textContaining('Tidal Break'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tangle'),
      420,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tangle'), findsOneWidget);
  });

  testWidgets('Codex search and role filter narrow the monster list', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MonsterCodexScreen()),
    );

    await tester.enterText(find.byType(TextField), 'night');
    await tester.pumpAndSettle();
    expect(find.text('Nightjar'), findsOneWidget);
    expect(find.text('Tidebreaker'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Support'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Solace'),
      400,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Glasswing'), findsOneWidget);
    expect(find.text('Solace'), findsOneWidget);
    expect(find.text('Emberwolf'), findsNothing);
  });

  testWidgets('Codex element filter narrows the monster list', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MonsterCodexScreen()),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, '🔥 Fire'));
    await tester.pumpAndSettle();

    expect(find.text('Emberwolf'), findsOneWidget);
    expect(find.text('Nightjar'), findsNothing);
    expect(find.text('Tidebreaker'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, '💧 Water'));
    await tester.pumpAndSettle();

    expect(find.text('Tidebreaker'), findsOneWidget);
    expect(find.text('Emberwolf'), findsNothing);
  });

  testWidgets('Codex compares two selected monsters side by side', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MonsterCodexScreen()));

    final firstCompare = find.byKey(const ValueKey('compare-tidebreaker'));
    await tester.ensureVisible(firstCompare);
    await tester.pumpAndSettle();
    await tester.tap(firstCompare);
    await tester.pumpAndSettle();

    final secondCompare = find.byKey(const ValueKey('compare-quarry'));
    await tester.scrollUntilVisible(
      secondCompare,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(secondCompare);
    await tester.pumpAndSettle();
    await tester.tap(secondCompare);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('MONSTER COMPARISON'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('MONSTER COMPARISON'), findsOneWidget);
    expect(find.text('NAME'), findsOneWidget);
    expect(find.text('VALUE'), findsOneWidget);
  });

  testWidgets('tutorial advances through its four short lessons', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TutorialScreen()),
    );

    expect(find.text('Win your monsters'), findsOneWidget);
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Build a balanced team'), findsOneWidget);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Use the elements'), findsOneWidget);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Take turns and battle'), findsOneWidget);
    expect(find.text('GOT IT'), findsOneWidget);
  });
}
