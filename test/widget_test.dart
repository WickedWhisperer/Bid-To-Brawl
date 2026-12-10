import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/data/history_storage.dart';
import 'package:bid_to_brawl/features/history/history_controller.dart';
import 'package:bid_to_brawl/main.dart';

void main() {
  testWidgets('home leads to the auction hand-off, then the bid picker', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: BidToBrawlApp()));

    expect(find.text('BID TO BRAWL'), findsOneWidget);

    await tester.tap(find.text('START A NEW MATCH'));
    await tester.pumpAndSettle();
    expect(find.text("Player 1, you're up"), findsOneWidget);

    await tester.tap(find.text('Ready'));
    await tester.pump();
    expect(find.text('Lock in bid'), findsOneWidget);
  });

  testWidgets('the history screen starts empty', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyStorageProvider.overrideWithValue(MemoryHistoryStorage()),
        ],
        child: const BidToBrawlApp(),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('MATCH HISTORY'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('MATCH HISTORY'));
    await tester.pumpAndSettle();

    expect(find.text('No matches yet. Play one!'), findsOneWidget);
  });
}
