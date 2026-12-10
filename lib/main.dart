import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/battle/sfx.dart';
import 'features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Sfx.loadSettings();
  runApp(const ProviderScope(child: BidToBrawlApp()));
}

class BidToBrawlApp extends StatelessWidget {
  const BidToBrawlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bid to Brawl',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFFB8F36B),
          onPrimary: const Color(0xFF17200D),
          secondary: const Color(0xFF39D6E8),
          tertiary: const Color(0xFFFFB84D),
          surface: const Color(0xFF101322),
          surfaceContainer: const Color(0xFF191D31),
          surfaceContainerHighest: const Color(0xFF252B43),
        ),
        scaffoldBackgroundColor: const Color(0xFF0B0E19),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101322),
          foregroundColor: Color(0xFFF4F5FA),
          centerTitle: true,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF191D31),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB8F36B),
            foregroundColor: const Color(0xFF17200D),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
