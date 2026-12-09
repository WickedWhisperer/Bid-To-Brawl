// TODO Implement this library.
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

  /// Mirror the picture (used for Player 2's side).
  final bool flip;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/characters/${character.id}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      // If a picture is missing, show a plain icon instead of crashing.
      errorBuilder: (_, _, _) =>
          SizedBox(width: size, height: size, child: const Icon(Icons.person)),
    );
    return flip ? Transform.flip(flipX: true, child: image) : image;
  }
}
