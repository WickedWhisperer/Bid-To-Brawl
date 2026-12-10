import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:bid_to_brawl/features/audio/audio_settings_screen.dart';
import 'package:bid_to_brawl/features/battle/sfx.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    Sfx.enabled = true;
    Sfx.volume = 1.0;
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

  testWidgets('volume slider updates and persists sound effect volume', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AudioSettingsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Slider), findsOneWidget);
    expect(Sfx.volume, 1.0);

    await tester.tapAt(tester.getCenter(find.byType(Slider)) - const Offset(90, 0));
    await tester.pumpAndSettle();

    expect(Sfx.volume, lessThan(1.0));
    final prefs = SharedPreferencesAsync();
    expect(await prefs.getDouble('sound_effects_volume'), Sfx.volume);
  });
  testWidgets('sound previews are available and respect the mute toggle', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AudioSettingsScreen()),
    );
    await tester.pumpAndSettle();

    for (final label in [
      'Hit',
      'Power Strike',
      'Mend',
      'Stun',
      'Guard',
      'Knockout',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    final hitPreview = find.widgetWithText(OutlinedButton, 'Hit');
    expect(tester.widget<OutlinedButton>(hitPreview).onPressed, isNotNull);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(tester.widget<OutlinedButton>(hitPreview).onPressed, isNull);
  });

}
