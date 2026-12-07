import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bid_to_brawl/main.dart';

void main() {
  testWidgets('opens on the hand-off screen, then shows the bid picker', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: BidToBrawlApp()));

    expect(find.text("Player 1, you're up"), findsOneWidget);

    await tester.tap(find.text('Ready'));
    await tester.pump();

    expect(find.text('Lock in bid'), findsOneWidget);
  });
}
