import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bid_to_brawl/features/auction/auction_screen.dart';

void main() {
  testWidgets('auction bid slider updates the selected bid', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AuctionScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ready'));
    await tester.pumpAndSettle();

    final sliderFinder = find.byType(Slider);
    expect(sliderFinder, findsOneWidget);

    final slider = tester.widget<Slider>(sliderFinder);
    final selectedBid = ((slider.min + slider.max) / 2).round();
    slider.onChanged!(selectedBid.toDouble());
    await tester.pump();

    expect(find.text('$selectedBid'), findsOneWidget);
    expect(tester.widget<Slider>(sliderFinder).value, selectedBid.toDouble());
  });
}
