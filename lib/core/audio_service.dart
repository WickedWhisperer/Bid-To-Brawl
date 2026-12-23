import 'dart:async';
import 'dart:math';

import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum MusicTrack { menu, auction, battle, boss }

enum StingerType { victory, defeat }

enum SfxId {
  uiHover,
  uiClick,
  uiLocked,
  bidPlace,
  bidPass,
  gavelSlam,
  attackWhoosh,
  turnPing,
  hitNormal,
  hitWeak,
  hitResist,
  aoeWhoosh,
  recharge,
  statusStun,
  statusBurn,
  statusShield,
  statusEmpower,
  monsterKo,
}

extension on MusicTrack {
  String get path => 'music/$name.mp3';
}

extension on SfxId {
  String get path => switch (this) {
    SfxId.attackWhoosh || SfxId.aoeWhoosh => 'sfx/aoe_whoosh',
    SfxId.statusEmpower => 'sfx/status_shield',
    _ => 'sfx/${name.replaceAllMapped(
        RegExp('[A-Z]'),
        (match) => '_${match[0]!.toLowerCase()}',
      )}',
  };
}

/// Asset-manifest-aware audio mixer. Missing audio remains completely silent.
class AudioService with WidgetsBindingObserver {
  AudioService();

  static AudioService? _instance;
  static AudioService? get instance => _instance;

  static const _duckFactor = 0.63;
  final Map<String, String> _audioAssets = {};
  final Map<SfxId, List<AudioPlayer>> _players = {};
  final Map<SfxId, String> _sfxPaths = {};
  final Map<SfxId, int> _playerIndex = {};
  final _random = Random();
  SettingsStore? _settings;
  MusicTrack? _activeTrack;
  MusicTrack? _pendingTrack;
  bool _webUnlocked = !kIsWeb;
  bool _disposed = false;
  bool _isDucked = false;

  MusicTrack? get activeTrack => _activeTrack;

  void playUiClick() => unawaited(playSfx(SfxId.uiClick));
  void playUiLocked() => unawaited(playSfx(SfxId.uiLocked));

  Future<void> init(
    SettingsStore settings, {
    void Function(double progress)? onProgress,
  }) async {
    _instance = this;
    _settings = settings;
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final asset in manifest.listAssets()) {
      if (asset.startsWith('assets/audio/')) {
        _audioAssets[asset.substring('assets/audio/'.length)] = asset;
      }
    }
    await FlameAudio.bgm.initialize();
    WidgetsBinding.instance.addObserver(this);
    const sfxIds = SfxId.values;
    for (var i = 0; i < sfxIds.length; i++) {
      final id = sfxIds[i];
      final path = _resolve('${id.path}.mp3') ?? _resolve('${id.path}.wav');
      if (path != null) {
        _sfxPaths[id] = path;
        final players = <AudioPlayer>[];
        for (var slot = 0; slot < 3; slot++) {
          final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
          try {
            await player.setSource(AssetSource(path));
            players.add(player);
          } on Object catch (_) {
            await player.dispose();
          }
        }
        if (players.isNotEmpty) {
          _players[id] = players;
        }
      }
      onProgress?.call((i + 1) / sfxIds.length);
    }
    final victory =
        _resolve('music/victory.mp3') ??
        _resolve('music/victory.wav') ??
        _resolve('sfx/victory.mp3') ??
        _resolve('sfx/victory.wav');
    final defeat =
        _resolve('music/defeat.mp3') ??
        _resolve('music/defeat.wav') ??
        _resolve('sfx/defeat.mp3') ??
        _resolve('sfx/defeat.wav');
    if (victory != null) {
      _audioAssets['__victory'] = victory;
    }
    if (defeat != null) {
      _audioAssets['__defeat'] = defeat;
    }
  }

  String? _resolve(String relative) =>
      _audioAssets.containsKey(relative) ? relative : null;

  Future<void> setMusicVolume(double value) async {
    final volume = value.clamp(0.0, 1.0);
    await _settings?.setMusicVol(volume);
    if (!_isDucked && FlameAudio.bgm.isPlaying) {
      await FlameAudio.bgm.audioPlayer.setVolume(volume);
    }
  }

  Future<void> setSfxVolume(double value) async {
    await _settings?.setSfxVol(value.clamp(0.0, 1.0));
  }

  Future<void> playMusic(MusicTrack track) async {
    if (_activeTrack == track && FlameAudio.bgm.isPlaying) {
      return;
    }
    _pendingTrack = track;
    if (!_webUnlocked) {
      return;
    }
    final path = _resolve(track.path);
    if (path == null || _disposed) {
      return;
    }
    try {
      await FlameAudio.bgm.play(path, volume: _settings?.musicVol ?? 0.5);
      _activeTrack = track;
    } on Object catch (_) {
      // Optional, not-yet-shipped sound files must not break the game.
    }
  }

  Future<void> playStinger(StingerType type) async {
    final path = _audioAssets['__${type.name}'];
    if (path != null) {
      await _playOneShot(path);
    }
  }

  Future<void> playSfx(SfxId id, {bool randomizePitch = true}) async {
    final players = _players[id];
    if (players == null || players.isEmpty || _disposed) {
      return;
    }
    final index = _playerIndex.update(
      id,
      (value) => (value + 1) % players.length,
      ifAbsent: () => 0,
    );
    final player = players[index];
    try {
      await player.stop();
      await player.setPlaybackRate(
        randomizePitch ? 0.94 + _random.nextDouble() * 0.12 : 1,
      );
      final path = _sfxPaths[id];
      if (path == null) return;
      await player.play(
        AssetSource(path),
        volume: _settings?.sfxVol ?? 0.85,
      );
    } on Object catch (_) {
      // A failed or unsupported audio backend safely degrades to silence.
    }
  }

  Future<void> _playOneShot(String path) async {
    try {
      final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
      await player.play(AssetSource(path), volume: _settings?.sfxVol ?? 0.85);
      await player.onPlayerComplete.first;
      await player.dispose();
    } on Object catch (_) {}
  }

  Future<void> duckMusic({
    Duration duration = const Duration(milliseconds: 250),
  }) async {
    if (_isDucked || !FlameAudio.bgm.isPlaying || _disposed) {
      return;
    }
    _isDucked = true;
    final player = FlameAudio.bgm.audioPlayer;
    try {
      await player.setVolume((_settings?.musicVol ?? 0.5) * _duckFactor);
      await Future<void>.delayed(duration);
      if (!_disposed) {
        final target = _settings?.musicVol ?? 0.5;
        for (var step = 1; step <= 8; step++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          if (_disposed) {
            break;
          }
          await player.setVolume(
            target * (_duckFactor + (1 - _duckFactor) * step / 8),
          );
        }
      }
    } on Object catch (_) {
    } finally {
      _isDucked = false;
    }
  }

  Future<void> unlockAudioForWeb() async {
    if (_webUnlocked) {
      return;
    }
    _webUnlocked = true;
    final pending = _pendingTrack;
    if (pending != null) {
      await playMusic(pending);
    }
  }

  Future<void> pauseForLifecycle() async {
    if (FlameAudio.bgm.isPlaying) {
      await FlameAudio.bgm.pause();
    }
  }

  Future<void> resumeFromLifecycle() async {
    if (_activeTrack != null &&
        FlameAudio.bgm.audioPlayer.state == PlayerState.paused) {
      await FlameAudio.bgm.resume();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      resumeFromLifecycle();
    } else {
      pauseForLifecycle();
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    if (identical(_instance, this)) {
      _instance = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    for (final players in _players.values) {
      for (final player in players) {
        await player.dispose();
      }
    }
    _players.clear();
    await FlameAudio.bgm.stop();
    await FlameAudio.bgm.dispose();
  }
}
