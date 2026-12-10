import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auction/auction_controller.dart';
import '../auction/auction_screen.dart';
import '../history/history_screen.dart';
import '../codex/monster_codex_screen.dart';
import '../tutorial/tutorial_screen.dart';
import '../audio/audio_settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF242039), Color(0xFF11111B), Color(0xFF090A10)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: colors.primary.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      'LOCAL TWO-PLAYER • PASS THE PHONE',
                      style: text.labelSmall?.copyWith(
                        color: colors.primary,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Icon(Icons.local_fire_department_rounded, size: 66, color: colors.primary),
                  const SizedBox(height: 12),
                  Text(
                    'BID TO BRAWL',
                    textAlign: TextAlign.center,
                    style: text.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Build your monster team. Outsmart your rival.\nSettle it in the arena.',
                    textAlign: TextAlign.center,
                    style: text.titleMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.72),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 34),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                      ),
                      onPressed: () {
                        ref.read(auctionControllerProvider.notifier).newGame();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AuctionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.sports_martial_arts_rounded),
                      label: const Text('START A NEW MATCH'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            side: BorderSide(color: colors.secondary.withValues(alpha: 0.55)),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const MonsterCodexScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.auto_stories_rounded),
                          label: const Text('MONSTER CODEX'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: BorderSide(color: colors.onSurface.withValues(alpha: 0.3)),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TutorialScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.school_rounded),
                      label: const Text('HOW TO PLAY'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: BorderSide(color: colors.onSurface.withValues(alpha: 0.3)),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const HistoryScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.history_rounded),
                      label: const Text('MATCH HISTORY'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: BorderSide(color: colors.onSurface.withValues(alpha: 0.3)),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AudioSettingsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('AUDIO SETTINGS'),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'DRAFT • BUILD • BATTLE',
                    style: text.labelMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.45),
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
