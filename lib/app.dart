import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/screens/loading_screen.dart';
import 'package:flutter/widgets.dart';

class BidToBrawlApp extends StatefulWidget {
  const BidToBrawlApp({super.key});

  @override
  State<BidToBrawlApp> createState() => BidToBrawlAppState();
}

class BidToBrawlAppState extends State<BidToBrawlApp> {
  SettingsStore? settings;
  GameData? gameData;
  AudioService? audio;
  bool _hasInteracted = false;

  void _initialized(
    SettingsStore loadedSettings,
    GameData loadedGameData,
    AudioService loadedAudio,
  ) {
    setState(() {
      settings = loadedSettings;
      gameData = loadedGameData;
      audio = loadedAudio;
    });
    if (_hasInteracted) {
      loadedAudio.unlockAudioForWeb();
    }
  }

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF121826),
    debugShowCheckedModeBanner: false,
    builder: (context, child) => ColoredBox(
      color: const Color(0xFF121826),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: settings == null || gameData == null || audio == null
            ? LoadingScreen(
                key: const ValueKey('loading'),
                onComplete: _initialized,
                onFirstInteraction: () {
                  _hasInteracted = true;
                  audio?.unlockAudioForWeb();
                },
              )
            : Listener(
                key: const ValueKey('home'),
                onPointerDown: (_) => audio?.unlockAudioForWeb(),
                child: Center(
                  child: DefaultTextStyle(
                    style: gameTextStyles.display.copyWith(
                      color: const Color(colorActiveGold),
                      fontSize: 64,
                    ),
                    child: const Text('Bid to Brawl'),
                  ),
                ),
              ),
      ),
    ),
  );
}
