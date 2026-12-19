import 'dart:async';

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/game/bid_to_brawl_game.dart';
import 'package:bid_to_brawl/ui/overlays/auction_guide_dialogue.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flame/game.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({
    super.key,
    required this.gameData,
    required this.settingsStore,
    required this.audioService,
    required this.hasActiveRun,
    required this.onNewLadder,
    required this.onContinue,
    required this.onLocalPvp,
    required this.onOpenCodex,
  });

  final GameData gameData;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final bool hasActiveRun;
  final VoidCallback onNewLadder;
  final VoidCallback onContinue;
  final VoidCallback onLocalPvp;
  final VoidCallback onOpenCodex;

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  late final BidToBrawlGame _backdrop;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    _backdrop = BidToBrawlGame.idleBackdrop(
      previewMonsters: widget.gameData.playableMonsters,
    );
    unawaited(widget.audioService.playMusic(MusicTrack.menu));
  }

  Future<void> _settings() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          backgroundColor: const Color(0xff1b2236),
          title: const Text('SETTINGS', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _volumeSlider('MUSIC', widget.settingsStore.musicVol, (value) {
                unawaited(widget.audioService.setMusicVolume(value));
                refresh(() {});
              }),
              _volumeSlider('SFX', widget.settingsStore.sfxVol, (value) {
                unawaited(widget.audioService.setSfxVolume(value));
                refresh(() {});
              }),
              SwitchListTile(
                title: const Text(
                  'Auction timer',
                  style: TextStyle(color: Colors.white),
                ),
                value: widget.settingsStore.auctionTimerEnabled,
                onChanged: (value) {
                  unawaited(widget.settingsStore.setAuctionTimerEnabled(value));
                  refresh(() {});
                },
              ),
              SwitchListTile(
                title: const Text(
                  'Mute audio',
                  style: TextStyle(color: Colors.white),
                ),
                value: _muted,
                onChanged: (value) {
                  _muted = value;
                  unawaited(
                    widget.audioService.setMusicVolume(
                      value ? 0 : widget.settingsStore.musicVol,
                    ),
                  );
                  unawaited(
                    widget.audioService.setSfxVolume(
                      value ? 0 : widget.settingsStore.sfxVol,
                    ),
                  );
                  refresh(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('DONE'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _volumeSlider(
    String label,
    double value,
    ValueChanged<double> changed,
  ) => Row(
    children: [
      SizedBox(
        width: 62,
        child: Text(label, style: const TextStyle(color: Colors.white)),
      ),
      Expanded(
        child: Slider(value: value.clamp(0, 1), onChanged: changed),
      ),
    ],
  );

  Future<void> _newRun() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xff1b2236),
        title: const Text(
          'START A NEW LADDER?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Your current ladder run will be reset.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('START NEW'),
          ),
        ],
      ),
    );
    if (yes == true) {
      widget.onNewLadder();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => widget.audioService.unlockAudioForWeb(),
    child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          GameWidget(game: _backdrop),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x44091322), Color(0xcc09111f)],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxHeight < 560;
                return Stack(
                  children: [
                    Positioned(
                      right: 12,
                      top: 8,
                      child: Row(
                        children: [
                          _round(
                            '?',
                            () => AuctionGuideDialog.show(
                              context,
                              activeMode: AuctionGuideMode.monsterDraft,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _round('⚙', _settings),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: EdgeInsets.only(top: compact ? 36 : 58),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ElementBadge.icon(
                                  GameIconId.gavel,
                                  size: compact ? 26 : 38,
                                ),
                                const SizedBox(width: 8),
                                OutlinedText(
                                  text: 'BID TO BRAWL',
                                  fontSize: compact ? 36 : 54,
                                ),
                                const SizedBox(width: 8),
                                ElementBadge.icon(
                                  GameIconId.key,
                                  size: compact ? 26 : 38,
                                ),
                              ],
                            ),
                            const Text(
                              'AUCTION · DRAFT · CONQUER',
                              style: TextStyle(
                                color: Color(0xffffd54f),
                                letterSpacing: 3,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      child: SizedBox(
                        width: 300,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.hasActiveRun) ...[
                              GlossyButton.gold(
                                label: 'CONTINUE LADDER',
                                minHeight: 52,
                                onPressed: widget.onContinue,
                              ),
                              const SizedBox(height: 8),
                              GlossyButton(
                                label: 'NEW LADDER',
                                minHeight: 46,
                                onPressed: _newRun,
                                gradientColors: const [
                                  Color(0xff5a6377),
                                  Color(0xff293449),
                                ],
                              ),
                            ] else
                              GlossyButton.gold(
                                label: 'PLAY LADDER',
                                minHeight: 54,
                                onPressed: widget.onNewLadder,
                              ),
                            const SizedBox(height: 10),
                            GlossyButton(
                              label: 'LOCAL PVP',
                              minHeight: 52,
                              onPressed: widget.onLocalPvp,
                            ),
                            const SizedBox(height: 8),
                            GlossyButton(
                              label: 'BESTIARIUM',
                              minHeight: 46,
                              onPressed: widget.onOpenCodex,
                              gradientColors: const [
                                Color(0xff687386),
                                Color(0xff30394b),
                              ],
                            ),
                          ],
                        ).animate().fadeIn(duration: 350.ms).slideY(begin: .15),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          // ignore: lines_longer_than_80_chars
                          'LADDER WINS: ${widget.settingsStore.ladderWins}  ·  PVP: ${widget.settingsStore.pvpPlayed}     v1.0.0',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  Widget _round(String label, VoidCallback action) => IconButton(
    onPressed: action,
    style: IconButton.styleFrom(
      backgroundColor: const Color(0xcc1b2236),
      foregroundColor: const Color(0xffffd54f),
    ),
    icon: Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
    ),
  );

  @override
  void dispose() {
    _backdrop.dispose();
    super.dispose();
  }
}
