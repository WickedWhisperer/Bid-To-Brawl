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
      padding: EdgeInsets.all(size * 0.04),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary.withValues(alpha: 0.24),
            colors.surfaceContainerHighest,
          ],
        ),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.42),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.10),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.12),
        child: flip ? Transform.flip(flipX: true, child: image) : image,
      ),
    );
  }
}
