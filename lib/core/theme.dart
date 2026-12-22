import 'package:bid_to_brawl/core/palette.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppPalette {
  // Core Canvas & Royal-Indigo Chrome
  static const Color backdrop = Color(GamePalette.backdrop);
  static const Color ink = Color(GamePalette.ink);
  static const Color panelDeep = Color(GamePalette.frameDeep);
  static const Color panelBase = Color(GamePalette.frame);
  static const Color panelLift = Color(GamePalette.frameLift);
  static const Color glassRim = Color(GamePalette.goldRim);

  // Additional Game Surface Tokens
  static const Color headerTealTop = Color(GamePalette.frame);
  static const Color headerTealBot = Color(GamePalette.frameDeep);
  static const Color insetWarmGrey = Color(0xFF7B8488);
  static const Color dockTrayTop = Color(0xFFDFC89F);
  static const Color dockTrayBot = Color(0xFFA88656);
  static const Color sunburstInner = Color(0xFFFFD85E);
  static const Color sunburstOuter = Color(0xFFE46B08);

  // Trim & High-Contrast Typography
  static const Color gold = Color(GamePalette.gold);
  static const Color goldBright = Color(0xFFFFE88A);
  static const Color goldDeep = Color(GamePalette.goldDeep);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFD6E6EE);
  static const Color textMuted = Color(0xFF9BB4C2);
  static const Color textOnGold = Color(0xFF2B1800);

  // Semantic Action Buttons (face top -> face bottom -> zero-blur bottom lip)
  static const Color ctaGreenTop = Color(GamePalette.green);
  static const Color ctaGreenBot = Color(GamePalette.greenDeep);
  static const Color ctaGreenLip = Color(0xFF124F0E);

  static const Color ctaGoldTop = Color(0xFFFFE156);
  static const Color ctaGoldBot = Color(0xFFE58E00);
  static const Color ctaGoldLip = Color(0xFF965100);

  static const Color ctaBlueTop = Color(GamePalette.blue);
  static const Color ctaBlueBot = Color(GamePalette.blueDeep);
  static const Color ctaBlueLip = Color(0xFF083A63);

  static const Color ctaRedTop = Color(GamePalette.danger);
  static const Color ctaRedBot = Color(GamePalette.dangerDeep);
  static const Color ctaRedLip = Color(0xFF690B09);

  static const Color lockedTop = Color(0xFF6D7C87);
  static const Color lockedBot = Color(0xFF39444D);
  static const Color lockedLip = Color(0xFF1C2329);

  // Dedicated CHARGE Battery Card
  static const Color chargeTop = Color(0xFFD6F3FF);
  static const Color chargeBot = Color(0xFF63C1EA);
  static const Color chargeLip = Color(0xFF0D5D88);

  // Combat Status Bars & Feedback
  static const Color hpHigh = Color(0xFF55C932);
  static const Color hpMid = Color(0xFFFFC107);
  static const Color hpLow = Color(0xFFF03737);
  static const Color hpEnemy = Color(0xFFF03737);
  static const Color stamina = Color(0xFF36BDFF);
  static const Color shield = Color(0xFF8EEAFF);
  static const Color dmgNormal = Color(0xFFFFFFFF);
  static const Color dmgWeak = Color(0xFFFFE156);
  static const Color dmgResist = Color(0xFFB0BEC5);
  static const Color healPop = Color(0xFF6CE048);
  static const Color critGlow = Color(0xFFFF7A18);

  // Element Tile Accents
  static const Color elFire = Color(GamePalette.fire);
  static const Color elWater = Color(GamePalette.water);
  static const Color elNature = Color(GamePalette.nature);
  static const Color elLight = Color(GamePalette.light);
  static const Color elDark = Color(GamePalette.dark);
  static const Color elSpecial = Color(0xFFEC4899);
}

abstract final class AppFonts {
  static const String display = 'LilitaOne';
  static const String body = 'Nunito';
}

class GameTextStyles {
  const GameTextStyles();

  TextStyle get display => const TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w400,
    color: AppPalette.textPrimary,
    decoration: TextDecoration.none,
    letterSpacing: 0.4,
  );

  TextStyle get body => const TextStyle(
    fontFamily: AppFonts.body,
    fontWeight: FontWeight.w700,
    color: AppPalette.textSecondary,
    decoration: TextDecoration.none,
    height: 1.32,
  );

  TextStyle get title => display.copyWith(fontSize: 22, height: 1.08);
  TextStyle get button => display.copyWith(fontSize: 17, height: 1.0);
  TextStyle get stat => display.copyWith(fontSize: 14, height: 1.0);
  TextStyle get caption => body.copyWith(
    fontSize: 11.5,
    fontWeight: FontWeight.w800,
    color: AppPalette.textMuted,
  );
}

const GameTextStyles gameTextStyles = GameTextStyles();

ThemeData buildGameTheme() {
  const scheme = ColorScheme.dark(
    primary: AppPalette.gold,
    onPrimary: AppPalette.textOnGold,
    secondary: AppPalette.ctaBlueTop,
    onSecondary: AppPalette.textPrimary,
    error: AppPalette.ctaRedTop,
    onError: AppPalette.textPrimary,
    surface: AppPalette.panelBase,
    onSurface: AppPalette.textPrimary,
    surfaceContainerLowest: AppPalette.ink,
    surfaceContainerLow: AppPalette.panelDeep,
    surfaceContainer: AppPalette.panelBase,
    surfaceContainerHigh: AppPalette.panelLift,
    outline: AppPalette.glassRim,
  );

  const textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 40,
      fontWeight: FontWeight.w400,
      color: AppPalette.textPrimary,
      decoration: TextDecoration.none,
    ),
    headlineMedium: TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 26,
      fontWeight: FontWeight.w400,
      color: AppPalette.textPrimary,
      decoration: TextDecoration.none,
    ),
    titleLarge: TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 20,
      fontWeight: FontWeight.w400,
      color: AppPalette.textPrimary,
      decoration: TextDecoration.none,
    ),
    titleMedium: TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 17,
      fontWeight: FontWeight.w400,
      color: AppPalette.textPrimary,
      decoration: TextDecoration.none,
    ),
    bodyLarge: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppPalette.textSecondary,
      decoration: TextDecoration.none,
      height: 1.35,
    ),
    bodyMedium: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppPalette.textSecondary,
      decoration: TextDecoration.none,
      height: 1.35,
    ),
    bodySmall: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      color: AppPalette.textMuted,
      decoration: TextDecoration.none,
    ),
    labelLarge: TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: AppPalette.textPrimary,
      decoration: TextDecoration.none,
    ),
    labelMedium: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: AppPalette.textPrimary,
      decoration: TextDecoration.none,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: AppFonts.body,
    scaffoldBackgroundColor: AppPalette.backdrop,
    canvasColor: AppPalette.backdrop,
    textTheme: textTheme,
    dialogTheme: DialogThemeData(
      backgroundColor: AppPalette.panelBase,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppPalette.gold, width: 2.5),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0x459EB5C0),
      thickness: 1.2,
    ),
    iconTheme: const IconThemeData(color: AppPalette.textPrimary),
  );
}
