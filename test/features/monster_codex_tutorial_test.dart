import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/features/codex/monster_codex_screen.dart';
import 'package:bid_to_brawl/features/tutorial/tutorial_screen.dart';

void main() {
  testWidgets('Monster Codex lists the launch roster and signature moves', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MonsterCodexScreen()),
    );

    expect(find.text('THE EIGHT ARENA CHAMPIONS'), findsOneWidget);
    expect(find.text('Tidebreaker'), findsOneWidget);
    expect(find.text('Quarry'), findsOneWidget);
    expect(find.text('Emberwolf'), findsOneWidget);
    expect(find.text('Nightjar'), findsOneWidget);
    expect(find.text('Glasswing'), findsOneWidget);
    expect(find.text('Solace'), findsOneWidget);
    expect(find.text('Hexline'), findsOneWidget);
    expect(find.text('Tangle'), findsOneWidget);
    expect(find.textContaining('Tidal Break'), findsOneWidget);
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
