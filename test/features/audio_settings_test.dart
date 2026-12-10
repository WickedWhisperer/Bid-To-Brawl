import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bid_to_brawl/features/audio/audio_settings_screen.dart';
import 'package:bid_to_brawl/features/battle/sfx.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Sfx.enabled = true;
  });

  testWidgets('audio setting updates and persists the sound effect toggle', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AudioSettingsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Battle sound effects'), findsOneWidget);
    expect(Sfx.enabled, isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(Sfx.enabled, isFalse);
    final prefs = SharedPreferencesAsync();
    expect(await prefs.getBool('sound_effects_enabled'), isFalse);
  });
}
