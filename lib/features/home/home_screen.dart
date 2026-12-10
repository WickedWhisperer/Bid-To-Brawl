import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auction/auction_controller.dart';
import '../auction/auction_screen.dart';
import '../history/history_screen.dart';
import '../battle/battle_practice_screen.dart';
import '../codex/monster_codex_screen.dart';
import '../tutorial/tutorial_screen.dart';
import '../audio/audio_settings_screen.dart';
import '../widgets/app_page_route.dart';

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
            colors: [Color(0xFF1C2948), Color(0xFF10182A), Color(0xFF090C18)],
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
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colors.primary.withValues(alpha: 0.24),
                          colors.secondary.withValues(alpha: 0.10),
                        ],
                      ),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.58),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.16),
                          blurRadius: 34,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: 66,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'BID TO BRAWL',
                    textAlign: TextAlign.center,
                    style: text.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.8,
                      shadows: [
                        Shadow(
                          color: colors.primary.withValues(alpha: 0.18),
                          blurRadius: 24,
                        ),
                      ],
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
                          AppPageRoute<void>(builder: (_) => const AuctionScreen()),
                        );
                      },
                      icon: const Icon(Icons.sports_martial_arts_rounded),
                      label: const Text('START A NEW MATCH'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: BorderSide(color: colors.secondary.withValues(alpha: 0.55)),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        AppPageRoute<void>(builder: (_) => const MonsterCodexScreen()),
                      ),
                      icon: const Icon(Icons.auto_stories_rounded),
                      label: const Text('MONSTER CODEX'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HomeAction(
                    label: 'BATTLE PRACTICE',
                    icon: Icons.fitness_center_rounded,
                    onPressed: () => Navigator.of(context).push(
                      AppPageRoute<void>(builder: (_) => const BattlePracticeScreen()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HomeAction(
                    label: 'HOW TO PLAY',
                    icon: Icons.school_rounded,
                    onPressed: () => Navigator.of(context).push(
                      AppPageRoute<void>(builder: (_) => const TutorialScreen()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HomeAction(
                    label: 'MATCH HISTORY',
                    icon: Icons.history_rounded,
                    onPressed: () => Navigator.of(context).push(
                      AppPageRoute<void>(builder: (_) => const HistoryScreen()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _HomeAction(
                    label: 'AUDIO SETTINGS',
                    icon: Icons.volume_up_rounded,
                    onPressed: () => Navigator.of(context).push(
                      AppPageRoute<void>(builder: (_) => const AudioSettingsScreen()),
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

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          side: BorderSide(color: colors.onSurface.withValues(alpha: 0.3)),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
