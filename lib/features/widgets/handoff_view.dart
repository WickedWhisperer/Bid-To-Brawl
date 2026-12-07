import 'package:material_ui/material_ui.dart';

/// "Pass the phone" screen shown before each player's secret turn.
class HandoffView extends StatelessWidget {
  const HandoffView({
    super.key,
    required this.player,
    required this.message,
    required this.onReady,
  });

  final int player;
  final String message;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Player ${player + 1}, you're up",
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(onPressed: onReady, child: const Text('Ready')),
        ],
      ),
    );
  }
}
