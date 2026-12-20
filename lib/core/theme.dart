import 'package:material_ui/material_ui.dart';

abstract final class AppPalette {
  // Core Canvas & Surfaces (warm royal-indigo, never muddy black-gray)
  static const Color backdrop = Color(0xFF0E1729);
  static const Color ink = Color(0xFF09101F);
  static const Color panelDeep = Color(0xFF14223D);
  static const Color panelBase = Color(0xFF1D3158);
  static const Color panelLift = Color(0xFF284375);
  static const Color glassRim = Color(0xFF4F74B3);

  // Trim & High-Contrast Typography
  static const Color gold = Color(0xFFF7C932);
  static const Color goldBright = Color(0xFFFFE47A);
  static const Color goldDeep = Color(0xFFB57C00);
  static const Color textPrimary = Color(0xFFFAFBFD);
  static const Color textSecondary = Color(0xFFD0DEF5);
  static const Color textMuted = Color(0xFF91A8CF);
  static const Color textOnGold = Color(0xFF2B1B00);

  // Action Buttons (face top -> face bottom -> 3D bottom lip)
  static const Color ctaGreenTop = Color(0xFF55E066);
  static const Color ctaGreenBot = Color(0xFF1FB33A);
  static const Color ctaGreenLip = Color(0xFF127524);

  static const Color ctaGoldTop = Color(0xFFFFDB4D);
  static const Color ctaGoldBot = Color(0xFFF2A600);
  static const Color ctaGoldLip = Color(0xFFA66600);

  static const Color ctaBlueTop = Color(0xFF4EB7FF);
  static const Color ctaBlueBot = Color(0xFF1A7AD9);
  static const Color ctaBlueLip = Color(0xFF0E4D91);

  static const Color ctaRedTop = Color(0xFFFF6961);
  static const Color ctaRedBot = Color(0xFFD92B2B);
  static const Color ctaRedLip = Color(0xFF8C1414);

  static const Color lockedTop = Color(0xFF5D6E8C);
  static const Color lockedBot = Color(0xFF3E4C66);
  static const Color lockedLip = Color(0xFF273145);

  // Combat Status Bars & Feedback
  static const Color hpHigh = Color(0xFF3BE34F);
  static const Color hpMid = Color(0xFFFFC107); // 25-50%
  static const Color hpLow = Color(0xFFFF4242);
  static const Color hpEnemy = Color(0xFFF04848);
  static const Color stamina = Color(0xFF28D7F7);
  static const Color shield = Color(0xFF8EEAFF);
  static const Color dmgNormal = Color(0xFFFFFFFF);
  static const Color dmgWeak = Color(0xFFFFE042);
  static const Color dmgResist = Color(0xFFB3C2DB);
  static const Color healPop = Color(0xFF59FF7D);
  static const Color critGlow = Color(0xFFFF7A18);

  // Elements
  static const Color elFire = Color(0xFFFF6B1A);
  static const Color elWater = Color(0xFF22A6F2);
  static const Color elNature = Color(0xFF3CC74B);
  static const Color elLight = Color(0xFFFFCE2E);
  static const Color elDark = Color(0xFF8B4CE6);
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
    fontWeight: FontWeight.w600,
    color: AppPalette.textSecondary,
    decoration: TextDecoration.none,
    height: 1.32,
  );

  TextStyle get title => display.copyWith(fontSize: 22, height: 1.08);
  TextStyle get button => display.copyWith(fontSize: 17, height: 1.0);
  TextStyle get stat => display.copyWith(fontSize: 14, height: 1.0);
  TextStyle get caption => body.copyWith(
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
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
      fontWeight: FontWeight.w600,
      color: AppPalette.textSecondary,
      decoration: TextDecoration.none,
      height: 1.35,
    ),
    bodyMedium: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppPalette.textSecondary,
      decoration: TextDecoration.none,
      height: 1.35,
    ),
    bodySmall: TextStyle(
      fontFamily: AppFonts.body,
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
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
      color: Color(0x404F74B3),
      thickness: 1.2,
    ),
    iconTheme: const IconThemeData(color: AppPalette.textPrimary),
  );
}
