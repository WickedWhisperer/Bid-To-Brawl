import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/data/history_storage.dart';
import 'package:bid_to_brawl/features/history/history_controller.dart';
import 'package:bid_to_brawl/main.dart';

void main() {
  testWidgets('home leads to the auction hand-off, then the bid picker', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: BidToBrawlApp()));

    expect(find.text('Bid to Brawl'), findsOneWidget);

    await tester.tap(find.text('Play'));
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

    await tester.tap(find.text('Match history'));
    await tester.pumpAndSettle();

    expect(find.text('No matches yet. Play one!'), findsOneWidget);
  });
}
