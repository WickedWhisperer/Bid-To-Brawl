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
    final colors = Theme.of(context).colorScheme;
    final accent = player == 0 ? colors.primary : colors.secondary;
    final text = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.16),
                colors.surfaceContainer,
                colors.surfaceContainerLow,
              ],
            ),
            border: Border.all(color: accent.withValues(alpha: 0.42)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.10),
                blurRadius: 32,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.12),
                  border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 26,
                    ),
                  ],
                ),
                child: Icon(
                  player == 0
                      ? Icons.bolt_rounded
                      : Icons.local_fire_department_rounded,
                  size: 52,
                  color: accent,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'PLAYER ${player + 1}',
                style: text.labelLarge?.copyWith(
                  color: accent,
                  letterSpacing: 2.4,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "You're up",
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 26),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onReady,
                  icon: const Icon(Icons.sports_martial_arts_rounded),
                  label: const Text('I\'M READY'),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'KEEP YOUR PICKS SECRET',
                style: text.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
