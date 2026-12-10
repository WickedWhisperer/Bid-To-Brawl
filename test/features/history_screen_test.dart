import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bid_to_brawl/data/history_storage.dart';
import 'package:bid_to_brawl/domain/match_record.dart';
import 'package:bid_to_brawl/features/history/history_controller.dart';
import 'package:bid_to_brawl/features/history/history_screen.dart';

MatchRecord _record(int? winner, int minute) => MatchRecord(
  playedAt: DateTime(2026, 12, 10, 12, minute),
  winner: winner,
  rounds: 4 + minute,
  teamOne: const ['Tidebreaker', 'Quarry'],
  teamTwo: const ['Emberwolf', 'Nightjar'],
);


void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('history shows match totals and recent match details', (
    tester,
  ) async {

    _useTallViewport(tester);
    final storage = MemoryHistoryStorage([
      jsonEncode(_record(0, 1).toJson()),
      jsonEncode(_record(1, 2).toJson()),
      jsonEncode(_record(null, 3).toJson()),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyStorageProvider.overrideWithValue(storage),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MATCH RECORD'), findsOneWidget);
    expect(find.text('PLAYED'), findsOneWidget);
    expect(find.text('PLAYER 1'), findsOneWidget);
    expect(find.text('PLAYER 2'), findsOneWidget);
    expect(find.text('DRAWS'), findsOneWidget);
    expect(find.text('MATCH INSIGHTS'), findsOneWidget);
    expect(find.text('P1 WIN RATE'), findsOneWidget);
    expect(find.text('P2 WIN RATE'), findsOneWidget);
    expect(find.text('AVG ROUNDS'), findsOneWidget);
    expect(find.text('33%'), findsNWidgets(2));
    expect(find.text('6.0'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Player 1 won'), findsOneWidget);
    expect(find.text('Player 2 won'), findsOneWidget);
    expect(find.text('Draw'), findsOneWidget);
    expect(find.textContaining('Tidebreaker'), findsNWidgets(3));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Player 1'));
    await tester.pumpAndSettle();
    expect(find.text('Player 1 won'), findsOneWidget);
    expect(find.text('Player 2 won'), findsNothing);
    expect(find.text('Draw'), findsNothing);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Draws'));
    await tester.pumpAndSettle();
    expect(find.text('Draw'), findsOneWidget);
    expect(find.text('Player 1 won'), findsNothing);
    expect(find.text('No matches for this filter.'), findsNothing);
  });

  testWidgets('history search finds monsters on either team and combines with result filter', (tester) async {

    _useTallViewport(tester);
    final storage = MemoryHistoryStorage([
      jsonEncode(_record(0, 1).toJson()),
      jsonEncode(_record(1, 2).toJson()),
      jsonEncode(_record(null, 3).toJson()),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyStorageProvider.overrideWithValue(storage),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'tIdEbReAkEr');
    await tester.pumpAndSettle();
    expect(find.text('Player 1 won'), findsOneWidget);
    expect(find.text('Player 2 won'), findsOneWidget);
    expect(find.text('Draw'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Player 2'));
    await tester.pumpAndSettle();
    expect(find.text('Player 2 won'), findsOneWidget);
    expect(find.text('Player 1 won'), findsNothing);
    expect(find.text('Draw'), findsNothing);
    expect(find.text('3'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'not-a-monster');
    await tester.pumpAndSettle();
    expect(find.text('No matches found for that monster.'), findsOneWidget);
  });

  testWidgets('match history can switch between newest and oldest first', (tester) async {

    _useTallViewport(tester);
    final storage = MemoryHistoryStorage([
      jsonEncode(_record(0, 1).toJson()),
      jsonEncode(_record(1, 2).toJson()),
      jsonEncode(_record(null, 3).toJson()),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyStorageProvider.overrideWithValue(storage),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final newest = find.text('2026-12-10 12:03');
    final oldest = find.text('2026-12-10 12:01');
    expect(tester.getTopLeft(newest).dy, lessThan(tester.getTopLeft(oldest).dy));

    await tester.tap(find.text('Newest first'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(oldest).dy, lessThan(tester.getTopLeft(newest).dy));
    expect(find.text('Oldest first'), findsOneWidget);
  });

  testWidgets('clearing history requires confirmation', (tester) async {
    _useTallViewport(tester);
    final storage = MemoryHistoryStorage([
      jsonEncode(_record(0, 1).toJson()),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyStorageProvider.overrideWithValue(storage),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();

    expect(find.text('Clear match history?'), findsOneWidget);
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(find.text('Player 1 won'), findsOneWidget);
    expect(await storage.load(), hasLength(1));

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CLEAR HISTORY'));
    await tester.pumpAndSettle();

    expect(find.text('No matches yet. Play one!'), findsOneWidget);
    expect(await storage.load(), isEmpty);
  });

  testWidgets('history can be filtered by date range', (tester) async {

    _useTallViewport(tester);
    final now = DateTime.now();
    final recent = MatchRecord(
      playedAt: now.subtract(const Duration(days: 2)),
      winner: 0,
      rounds: 5,
      teamOne: const ['Tidebreaker'],
      teamTwo: const ['Quarry'],
    );
    final older = MatchRecord(
      playedAt: now.subtract(const Duration(days: 20)),
      winner: 1,
      rounds: 8,
      teamOne: const ['Emberwolf'],
      teamTwo: const ['Nightjar'],
    );
    final storage = MemoryHistoryStorage([
      jsonEncode(recent.toJson()),
      jsonEncode(older.toJson()),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyStorageProvider.overrideWithValue(storage),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Player 1 won'), findsOneWidget);
    expect(find.text('Player 2 won'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Last 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('Player 1 won'), findsOneWidget);
    expect(find.text('Player 2 won'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Last 30 days'));
    await tester.pumpAndSettle();
    expect(find.text('Player 1 won'), findsOneWidget);
    expect(find.text('Player 2 won'), findsOneWidget);
  });
}
