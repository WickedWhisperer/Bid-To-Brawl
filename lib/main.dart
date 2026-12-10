import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/battle/sfx.dart';
import 'features/home/home_screen.dart';

const _ink = Color(0xFF090C18);
const _panel = Color(0xFF151B2D);
const _panelRaised = Color(0xFF202942);
const _lime = Color(0xFFC5F36A);
const _cyan = Color(0xFF54DDF0);
const _violet = Color(0xFF9B83FF);
const _text = Color(0xFFF4F5FC);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Sfx.loadSettings();
  runApp(const ProviderScope(child: BidToBrawlApp()));
}

class BidToBrawlApp extends StatelessWidget {
  const BidToBrawlApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _violet,
        brightness: Brightness.dark,
      ).copyWith(
        primary: _lime,
        onPrimary: const Color(0xFF18210C),
        secondary: _cyan,
        onSecondary: const Color(0xFF062027),
        tertiary: const Color(0xFFFFB95C),
        surface: _ink,
        surfaceContainerLowest: const Color(0xFF0D1220),
        surfaceContainerLow: const Color(0xFF11182A),
        surfaceContainer: _panel,
        surfaceContainerHigh: const Color(0xFF1B243A),
        surfaceContainerHighest: _panelRaised,
        onSurface: _text,
        onSurfaceVariant: const Color(0xFFADB8CE),
        outline: const Color(0xFF46516B),
        outlineVariant: const Color(0xFF303B55),
      ),
      scaffoldBackgroundColor: _ink,
    );

    return MaterialApp(
      title: 'Bid to Brawl',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        textTheme: base.textTheme.copyWith(
          displayLarge: base.textTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -1.5,
            height: 1.0,
          ),
          displayMedium: base.textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -1.1,
          ),
          headlineLarge: base.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.35,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.35,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _ink,
          foregroundColor: _text,
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          titleTextStyle: TextStyle(
            color: _text,
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
          ),
        ),
        cardTheme: CardThemeData(
          color: _panel,
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 3),
          shadowColor: Colors.black.withValues(alpha: 0.24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF29344D), width: 1),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _lime,
            foregroundColor: const Color(0xFF18210C),
            disabledBackgroundColor: const Color(0xFF38432C),
            disabledForegroundColor: const Color(0xFF9AA58B),
            minimumSize: const Size(48, 52),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
            elevation: 2,
            shadowColor: _lime.withValues(alpha: 0.22),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 0.65,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _text,
            minimumSize: const Size(44, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            side: const BorderSide(color: Color(0xFF46516B)),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: _cyan,
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: _cyan,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _panel,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFF35415C)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFF35415C)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: _cyan, width: 1.6),
          ),
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: _lime,
          inactiveTrackColor: const Color(0xFF35415C),
          thumbColor: _lime,
          overlayColor: _lime.withValues(alpha: 0.15),
          valueIndicatorColor: _panelRaised,
          valueIndicatorTextStyle: const TextStyle(
            color: _text,
            fontWeight: FontWeight.w800,
          ),
          trackHeight: 5,
        ),
        chipTheme: base.chipTheme.copyWith(
          backgroundColor: _panelRaised,
          selectedColor: _lime.withValues(alpha: 0.18),
          side: const BorderSide(color: Color(0xFF35415C)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          labelStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFF2A354D),
          thickness: 1,
          space: 20,
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: _lime,
          linearTrackColor: Color(0xFF303B55),
          circularTrackColor: Color(0xFF303B55),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: _panel,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFF35415C)),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _panelRaised,
          contentTextStyle: const TextStyle(color: _text),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
