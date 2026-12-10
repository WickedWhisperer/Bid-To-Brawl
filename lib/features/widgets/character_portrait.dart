import 'package:material_ui/material_ui.dart';

import '../../domain/character.dart';

/// A character's artwork, loaded by its id.
class CharacterPortrait extends StatelessWidget {
  const CharacterPortrait({
    super.key,
    required this.character,
    this.size = 96,
    this.flip = false,
  });

  final Character character;
  final double size;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final image = Image.asset(
      'assets/images/characters/${character.id}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(
        width: size,
        height: size,
        child: Icon(Icons.pets_rounded, size: size * 0.42),
      ),
    );

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.035),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.secondary.withValues(alpha: 0.22),
            colors.primary.withValues(alpha: 0.12),
            colors.surfaceContainerHighest,
          ],
        ),
        border: Border.all(
          color: colors.secondary.withValues(alpha: 0.48),
          width: 1.35,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.secondary.withValues(alpha: 0.13),
            blurRadius: size * 0.16,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: size * 0.12,
            offset: Offset(0, size * 0.055),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.16),
        child: flip ? Transform.flip(flipX: true, child: image) : image,
      ),
    );
  }
}
