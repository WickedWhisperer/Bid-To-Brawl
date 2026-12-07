import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/auction/auction_screen.dart';

void main() {
  // ProviderScope is where Riverpod keeps all its state.
  runApp(const ProviderScope(child: BidToBrawlApp()));
}

class BidToBrawlApp extends StatelessWidget {
  const BidToBrawlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bid to Brawl',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepOrange,
          brightness: Brightness.dark,
        ),
      ),
      home: const AuctionScreen(),
    );
  }
}
