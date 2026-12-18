import 'package:bid_to_brawl/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the Bid to Brawl title', (tester) async {
    await tester.pumpWidget(const BidToBrawlApp());

    expect(find.text('Bid to Brawl'), findsOneWidget);
  });
}
