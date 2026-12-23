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
  attackHeavyWhoosh,
  monsterHurt,
  hitNormal,
  hitWeak,
  hitResist,
  fireImpact,
  waterImpact,
  electricImpact,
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
  List<String> get paths => switch (this) {
    SfxId.uiHover => ['sfx/ui_hover.mp3'],
    SfxId.uiClick => ['sfx/ui_click.mp3'],
    SfxId.uiLocked => ['sfx/ui_locked.mp3'],
    SfxId.bidPlace => ['sfx/bid_place.mp3'],
    SfxId.bidPass => ['sfx/bid_pass.mp3'],
    SfxId.gavelSlam => ['sfx/gavel_slam.mp3'],
    SfxId.attackWhoosh => ['sfx/attack_01.ogg', 'sfx/attack_03.ogg'],
    SfxId.attackHeavyWhoosh => ['sfx/attack_02.ogg', 'sfx/attack_03.ogg'],
    SfxId.monsterHurt => [
      'sfx/hurt_01.ogg',
      'sfx/hurt_02.ogg',
      'sfx/hurt_03.ogg',
    ],
    SfxId.hitNormal => [
      'sfx/impactPunch_medium_000.ogg',
      'sfx/impactPunch_medium_003.ogg',
    ],
    SfxId.hitWeak => [
      'sfx/impactPunch_heavy_001.ogg',
      'sfx/impactPunch_heavy_003.ogg',
    ],
    SfxId.hitResist => [
      'sfx/impactPlate_heavy_000.ogg',
      'sfx/impactMetal_heavy_000.ogg',
    ],
    SfxId.fireImpact => [
      'sfx/Fire Spell Impact 1.wav',
      'sfx/Fire Spell Impact 2.wav',
      'sfx/Fire Spell Impact 3.wav',
      'sfx/Fire Spell Impact 4.wav',
      'sfx/Fire Spell Impact 5.wav',
    ],
    SfxId.waterImpact => [
      'sfx/Water Spell Impact 1.wav',
      'sfx/Water Spell Impact 2.wav',
      'sfx/Water Spell Impact 3.wav',
      'sfx/Water Spell Impact 4.wav',
      'sfx/Water Spell Impact 5.wav',
    ],
    SfxId.electricImpact => [
      'sfx/Lightning Spell Impact 1.wav',
      'sfx/Lightning Spell Impact 2.wav',
      'sfx/Lightning Spell Impact 3.wav',
      'sfx/Lightning Spell Impact 4.wav',
      'sfx/Lightning Spell Impact 5.wav',
    ],
    SfxId.aoeWhoosh => ['sfx/aoe_whoosh.mp3'],
    SfxId.recharge => ['sfx/recharge.mp3'],
    SfxId.statusStun => ['sfx/status_stun.mp3'],
    SfxId.statusBurn => ['sfx/status_burn.mp3'],
    SfxId.statusShield => ['sfx/status_shield.mp3'],
    // No distinct empowerment cue was included; do not reuse the shield sound.
    SfxId.statusEmpower => const [],
    SfxId.monsterKo => [
      'sfx/grunt_01.ogg',
      'sfx/grunt_02.ogg',
      'sfx/grunt_03.ogg',
      'sfx/grunt_06.ogg',
      'sfx/roar_01.ogg',
      'sfx/roar_03.ogg',
    ],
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
  final Map<SfxId, List<String>> _sfxPaths = {};
  final Map<SfxId, int> _playerIndex = {};
  final Map<SfxId, String> _lastPathBySfx = {};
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
      final paths = id.paths.map(_resolve).whereType<String>().toList();
      if (paths.isNotEmpty) {
        _sfxPaths[id] = paths;
        final players = <AudioPlayer>[];
        for (var slot = 0; slot < 3; slot++) {
          final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
          try {
            await player.setSource(AssetSource(paths.first));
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
      final paths = _sfxPaths[id];
      if (paths == null || paths.isEmpty) return;
      var path = paths[_random.nextInt(paths.length)];
      final previousPath = _lastPathBySfx[id];
      if (paths.length > 1 && path == previousPath) {
        final previousIndex = paths.indexOf(path);
        path = paths[(previousIndex + 1 + _random.nextInt(paths.length - 1)) %
            paths.length];
      }
      _lastPathBySfx[id] = path;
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
    _lastPathBySfx.clear();
    await FlameAudio.bgm.stop();
    await FlameAudio.bgm.dispose();
  }
}
