import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auction/auction_controller.dart';
import '../auction/auction_screen.dart';
import '../history/history_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bid to Brawl',
                  style: text.displaySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text('Win heroes at auction, then fight.'),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () {
                    // Every game starts with a fresh auction.
                    ref.read(auctionControllerProvider.notifier).newGame();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AuctionScreen(),
                      ),
                    );
                  },
                  child: const Text('Play'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HistoryScreen(),
                    ),
                  ),
                  child: const Text('Match history'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
