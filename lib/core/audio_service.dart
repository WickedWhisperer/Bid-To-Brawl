// ignore_for_file: use_setters_to_change_properties

import 'dart:async';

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
  aoeWhoosh,
  recharge,
  statusStun,
  statusBurn,
  statusShield,
  statusEmpower,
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
    SfxId.aoeWhoosh => ['sfx/aoe_whoosh.mp3'],
    SfxId.recharge => ['sfx/recharge.mp3'],
    SfxId.statusStun => ['sfx/status_stun.mp3'],
    SfxId.statusBurn => ['sfx/status_burn.mp3'],
    SfxId.statusShield => ['sfx/status_shield.mp3'],
    // No distinct empowerment cue was included; do not reuse the shield sound.
    SfxId.statusEmpower => const [],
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
  SettingsStore? _settings;
  MusicTrack? _activeTrack;
  MusicTrack? _pendingTrack;
  bool _webUnlocked = !kIsWeb;
  bool _disposed = false;
  bool _isDucked = false;
  int _fireImpactIndex = 0;
  int _hurtVoiceIndex = 0;
  int _deathVoiceIndex = 0;
  int _mediumImpactIndex = 0;
  int _heavyImpactIndex = 0;
  bool _combatMode = false;
  final Map<String, AudioPool> _oneShotPools = {};

  static const _fireImpactPaths = <String>[
    'sfx/Fire Spell Impact 1.wav',
    'sfx/Fire Spell Impact 2.wav',
    'sfx/Fire Spell Impact 3.wav',
    'sfx/Fire Spell Impact 4.wav',
    'sfx/Fire Spell Impact 5.wav',
  ];
  static const _mediumImpactPaths = <String>[
    'sfx/impactPunch_medium_000.ogg',
    'sfx/impactPunch_medium_003.ogg',
  ];
  static const _heavyImpactPaths = <String>[
    'sfx/impactPunch_heavy_001.ogg',
    'sfx/impactPunch_heavy_003.ogg',
  ];
  static const _hurtVoicePaths = <String>[
    'sfx/hurt_01.ogg',
    'sfx/hurt_02.ogg',
    'sfx/hurt_03.ogg',
  ];
  static const _deathVoicePaths = <String>[
    'sfx/die_01.ogg',
    'sfx/die_02.ogg',
  ];

  static const _combatOneShotPaths = <String>[
    'sfx/attack_01.ogg',
    'sfx/attack_02.ogg',
    'sfx/attack_03.ogg',
    'sfx/grunt_01.ogg',
    'sfx/grunt_02.ogg',
    'sfx/grunt_03.ogg',
    'sfx/grunt_06.ogg',
    'sfx/monster_01.ogg',
    'sfx/monster_03.ogg',
    'sfx/monster_05.ogg',
    'sfx/monster_08.ogg',
    'sfx/monster_10.ogg',
    'sfx/monster_12.ogg',
    'sfx/scream_01.ogg',
    ..._hurtVoicePaths,
    ..._deathVoicePaths,
    ..._mediumImpactPaths,
    ..._heavyImpactPaths,
    ..._fireImpactPaths,
  ];

  MusicTrack? get activeTrack => _activeTrack;

  /// Suppresses interface feedback while a battle screen is active.
  void setCombatMode(bool enabled) => _combatMode = enabled;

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
    for (final relative in _combatOneShotPaths) {
      await _prepareOneShotPool(relative);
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
      await _prepareOneShotPool(victory);
    }
    if (defeat != null) {
      _audioAssets['__defeat'] = defeat;
      await _prepareOneShotPool(defeat);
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

  Future<void> playSfx(SfxId id) async {
    if (_combatMode &&
        (id == SfxId.uiHover || id == SfxId.uiClick || id == SfxId.uiLocked)) {
      return;
    }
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
      await player.setPlaybackRate(1);
      final paths = _sfxPaths[id];
      if (paths == null || paths.isEmpty) {
        return;
      }
      final path = paths.first;
      await player.play(
        AssetSource(path),
        volume: _settings?.sfxVol ?? 0.85,
      );
    } on Object catch (_) {
      // A failed or unsupported audio backend safely degrades to silence.
    }
  }

  /// Reviewed attack cue shared by each monster family.
  static String attackAssetForMonster(
    String monsterId, {
    required bool heavy,
  }) => switch (monsterId) {
    'pyroclaw' => 'sfx/attack_02.ogg',
    'cinderdart' => heavy ? 'sfx/attack_03.ogg' : 'sfx/attack_02.ogg',
    _ => 'sfx/attack_01.ogg',
  };

  /// Reviewed vocal routing. Dreadmonarch uses the large-monster voice set.
  static String voiceAssetForMonster(
    String monsterId, {
    required bool heavy,
    required bool aoe,
  }) {
    const signatures = <String, String>{
      'pyroclaw': 'sfx/monster_01.ogg',
      'cinderdart': 'sfx/monster_10.ogg',
      'tideguard': 'sfx/monster_03.ogg',
      'briarhide': 'sfx/monster_08.ogg',
      'dreadmonarch': 'sfx/monster_12.ogg',
      'luxwing': 'sfx/monster_05.ogg',
      'vexshade': 'sfx/monster_05.ogg',
    };
    const grunts = <String, String>{
      'pyroclaw': 'sfx/grunt_02.ogg',
      'cinderdart': 'sfx/grunt_02.ogg',
      'tideguard': 'sfx/grunt_01.ogg',
      'briarhide': 'sfx/grunt_03.ogg',
      'dreadmonarch': 'sfx/grunt_06.ogg',
    };
    if (monsterId == 'luxwing' && (aoe || heavy)) {
      return 'sfx/scream_01.ogg';
    }
    if (heavy) {
      return grunts[monsterId] ?? signatures[monsterId] ?? 'sfx/monster_05.ogg';
    }
    return signatures[monsterId] ?? 'sfx/monster_05.ogg';
  }

  Future<void> playMonsterVoice(
    String monsterId, {
    required bool heavy,
    required bool aoe,
  }) => _playOneShot(voiceAssetForMonster(monsterId, heavy: heavy, aoe: aoe));

  /// Cycles through the five fire impacts approved in the manual review.
  Future<void> playFireImpact() {
    final relative =
        _fireImpactPaths[_fireImpactIndex % _fireImpactPaths.length];
    _fireImpactIndex++;
    return _playOneShot(relative);
  }

  Future<void> playMonsterAttack(String monsterId, {required bool heavy}) =>
      _playOneShot(attackAssetForMonster(monsterId, heavy: heavy));

  /// One contact cue per attack; AoE callers must not play this per target.
  Future<void> playCombatImpact({required bool heavy}) {
    final paths = heavy ? _heavyImpactPaths : _mediumImpactPaths;
    if (heavy) {
      final path = paths[_heavyImpactIndex % paths.length];
      _heavyImpactIndex++;
      return _playOneShot(path);
    }
    final path = paths[_mediumImpactIndex % paths.length];
    _mediumImpactIndex++;
    return _playOneShot(path);
  }

  /// Short, varied creature reaction for a single-target hit.
  Future<void> playMonsterHurt() {
    final path = _hurtVoicePaths[_hurtVoiceIndex % _hurtVoicePaths.length];
    _hurtVoiceIndex++;
    return _playOneShot(path);
  }

  /// A single defeat cue is reserved for the KO sequence.
  Future<void> playMonsterDefeat() {
    final path = _deathVoicePaths[_deathVoiceIndex % _deathVoicePaths.length];
    _deathVoiceIndex++;
    return _playOneShot(path);
  }

  Future<void> _prepareOneShotPool(String relative) async {
    if (_oneShotPools.containsKey(relative) || _resolve(relative) == null) {
      return;
    }
    try {
      _oneShotPools[relative] = await FlameAudio.createPool(
        relative,
        maxPlayers: 3,
      );
    } on Object catch (_) {
      // Missing/unsupported optional samples remain silent.
    }
  }

  Future<void> _playOneShot(String relative) async {
    if (_disposed) {
      return;
    }
    final pool = _oneShotPools[relative];
    if (pool == null) {
      return;
    }
    try {
      await pool.start(volume: _settings?.sfxVol ?? 0.85);
    } on Object catch (_) {
      // Audio failure must never interrupt battle playback.
    }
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
    for (final pool in _oneShotPools.values) {
      await pool.dispose();
    }
    _oneShotPools.clear();
    await FlameAudio.bgm.stop();
    await FlameAudio.bgm.dispose();
  }
}
