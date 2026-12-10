import 'package:material_ui/material_ui.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  int _step = 0;

  static const _steps = <({IconData icon, String title, String body, String tip})>[
    (
      icon: Icons.gavel_rounded,
      title: 'Win your monsters',
      body: 'Players take turns on one phone. Each player secretly locks a bid for the revealed monster, then the result is shown.',
      tip: 'You start with 120 credits. A normal bid must be at least 5. You can also pass.',
    ),
    (
      icon: Icons.groups_rounded,
      title: 'Build a balanced team',
      body: 'Draft three monsters. Tanks protect, Damage fighters hit hard, Supports heal, and Controllers can stun.',
      tip: 'Mixing roles can activate team synergies. Check the Monster Codex whenever you need details.',
    ),
    (
      icon: Icons.auto_awesome_rounded,
      title: 'Use the elements',
      body: 'Every monster has an element. The counter cycle is Water > Fire > Nature > Earth > Air > Shadow > Light > Arcane > Water.',
      tip: 'A strong matchup deals 50% more damage. A weak matchup deals 25% less.',
    ),
    (
      icon: Icons.sports_martial_arts_rounded,
      title: 'Take turns and battle',
      body: 'Each living monster gets its own turn. Faster monsters act earlier. Choose Attack, Defend or the monster’s special ability.',
      tip: 'When the active player changes, pass the phone. Knock out the entire enemy team to win.',
    ),
  ];

  void _next() {
    if (_step == _steps.length - 1) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final step = _steps[_step];

    return Scaffold(
      appBar: AppBar(
        title: const Text('HOW TO PLAY'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('SKIP'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (_step + 1) / _steps.length,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('${_step + 1}/${_steps.length}', style: text.labelLarge),
                ],
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Column(
                  key: ValueKey(_step),
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.primary.withValues(alpha: 0.13),
                        border: Border.all(color: colors.primary.withValues(alpha: 0.5)),
                      ),
                      child: Icon(step.icon, size: 54, color: colors.primary),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      step.title,
                      textAlign: TextAlign.center,
                      style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      step.body,
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.secondary.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        step.tip,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_step == _steps.length - 1 ? 'GOT IT' : 'NEXT'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to main menu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
