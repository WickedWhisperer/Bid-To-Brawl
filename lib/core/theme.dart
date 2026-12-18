import 'package:bid_to_brawl/core/constants.dart';
import 'package:flutter/painting.dart';
import 'package:google_fonts/google_fonts_lite.dart';

class GameTextStyles {
  const GameTextStyles({required this.display, required this.body});

  final TextStyle display;
  final TextStyle body;
}

final GameTextStyles gameTextStyles = _createGameTextStyles();

GameTextStyles _createGameTextStyles() {
  try {
    return GameTextStyles(
      display: GoogleFontsLite.getFont('Lilita One'),
      body: GoogleFontsLite.getFont('Nunito'),
    );
  } on Exception {
    return const GameTextStyles(
      display: TextStyle(
        fontFamily: 'sans-serif',
        color: Color(colorActiveGold),
        fontWeight: FontWeight.bold,
      ),
      body: TextStyle(
        fontFamily: 'sans-serif',
        color: Color(colorGoldRim),
      ),
    );
  }
}
