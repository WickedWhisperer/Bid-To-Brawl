import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Plays sound effects. All audio goes through here, so a missing file or an
/// audio problem can never crash the game.
class Sfx {
  const Sfx._();

  static const _files = [
    'hit.wav',
    'power_strike.wav',
    'mend.wav',
    'stun.wav',
    'guard.wav',
    'ko.wav',
  ];

  /// Older flame_audio versions look inside assets/audio/ by themselves, so
  /// this is empty. If you get "unable to load asset" errors, set it to
  /// 'assets/audio/' (newer versions want the full path).
  static const _prefix = '';

  static const _settingsKey = 'sound_effects_enabled';
  static const _volumeKey = 'sound_effects_volume';

  static bool enabled = true;
  static double volume = 1.0;

  /// Restores the player's sound preference before the first screen appears.
  static Future<void> loadSettings() async {
    final prefs = SharedPreferencesAsync();
    try {
      enabled = await prefs.getBool(_settingsKey) ?? true;
      volume = (await prefs.getDouble(_volumeKey) ?? 1.0).clamp(0.0, 1.0).toDouble();
    } catch (e) {
      debugPrint('Sfx settings load failed: $e');
    }
  }

  /// Loads every file up front so the first hit isn't delayed.
  static Future<void> preload() async {
    try {
      await FlameAudio.audioCache.loadAll([
        for (final f in _files) '$_prefix$f',
      ]);
    } catch (e) {
      debugPrint('Sfx preload failed: $e');
    }
  }

  static Future<void> play(String file) async {
    if (!enabled || volume <= 0) return;
    try {
      await FlameAudio.play('$_prefix$file', volume: volume);
    } catch (e) {
      debugPrint('Sfx play failed: $e');
    }
  }
}
