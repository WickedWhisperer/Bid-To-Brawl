import 'dart:async';

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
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
  static const _secondaryGradient = [Color(0xFF5D6B82), Color(0xFF2D394F)];
  static const _secondaryLip = Color(0xFF1B2333);

  late final BidToBrawlGame _backdrop;
  double _preMuteMusic = 0.7;
  double _preMuteSfx = 0.8;

  @override
  void initState() {
    super.initState();
    _backdrop = BidToBrawlGame.idleBackdrop(
      previewMonsters: widget.gameData.playableMonsters,
    );
    if (widget.settingsStore.musicVol > 0) {
      _preMuteMusic = widget.settingsStore.musicVol;
    }
    if (widget.settingsStore.sfxVol > 0) {
      _preMuteSfx = widget.settingsStore.sfxVol;
    }
    unawaited(widget.audioService.playMusic(MusicTrack.menu));
  }

  @override
  void dispose() {
    _backdrop.dispose();
    super.dispose();
  }

  Future<void> _settings() {
    var musicVol = widget.settingsStore.musicVol;
    var sfxVol = widget.settingsStore.sfxVol;
    return showDialog<void>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.72),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) {
          final isMuted = musicVol <= 0.001 && sfxVol <= 0.001;
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 390),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppPalette.panelBase,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppPalette.gold, width: 2.8),
                boxShadow: const [
                  BoxShadow(
                    color: AppPalette.ink,
                    offset: Offset(0, 6),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const OutlinedText(
                      text: 'SETTINGS',
                      fontSize: 24,
                      strokeWidth: 3,
                      fillColor: AppPalette.goldBright,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 12),
                    _volumeSlider('MUSIC', musicVol, (v) {
                      refresh(() {
                        musicVol = v;
                        if (v > 0) {
                          _preMuteMusic = v;
                        }
                      });
                      unawaited(widget.audioService.setMusicVolume(v));
                    }),
                    _volumeSlider('SFX', sfxVol, (v) {
                      refresh(() {
                        sfxVol = v;
                        if (v > 0) {
                          _preMuteSfx = v;
                        }
                      });
                      unawaited(widget.audioService.setSfxVolume(v));
                    }),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        'Auction timer',
                        style: gameTextStyles.body.copyWith(
                          color: AppPalette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: widget.settingsStore.auctionTimerEnabled,
                      onChanged: (value) {
                        unawaited(
                          widget.settingsStore.setAuctionTimerEnabled(value),
                        );
                        refresh(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        'Mute audio',
                        style: gameTextStyles.body.copyWith(
                          color: AppPalette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: isMuted,
                      onChanged: (value) {
                        refresh(() {
                          if (value) {
                            if (musicVol > 0) {
                              _preMuteMusic = musicVol;
                            }
                            if (sfxVol > 0) {
                              _preMuteSfx = sfxVol;
                            }
                            musicVol = 0;
                            sfxVol = 0;
                          } else {
                            musicVol = _preMuteMusic > 0 ? _preMuteMusic : 0.7;
                            sfxVol = _preMuteSfx > 0 ? _preMuteSfx : 0.8;
                          }
                        });
                        unawaited(widget.audioService.setMusicVolume(musicVol));
                        unawaited(widget.audioService.setSfxVolume(sfxVol));
                      },
                    ),
                    const SizedBox(height: 10),
                    GlossyButton.gold(
                      label: 'DONE',
                      minHeight: 42,
                      onPressed: () => Navigator.pop(dialogContext),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _volumeSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) => Row(
    children: [
      SizedBox(
        width: 58,
        child: Text(
          label,
          style: gameTextStyles.display.copyWith(
            color: AppPalette.goldBright,
            fontSize: 13.5,
          ),
        ),
      ),
      Expanded(
        child: Slider(
          value: value.clamp(0.0, 1.0),
          activeColor: AppPalette.gold,
          inactiveColor: AppPalette.panelDeep,
          onChanged: onChanged,
        ),
      ),
    ],
  );

  Future<void> _newRun() async {
    final yes = await showDialog<bool>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.72),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppPalette.panelBase,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.gold, width: 2.8),
            boxShadow: const [
              BoxShadow(
                color: AppPalette.ink,
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OutlinedText(
                text: 'NEW LADDER?',
                fontSize: 23,
                strokeWidth: 3,
                fillColor: AppPalette.goldBright,
                maxLines: 1,
              ),
              const SizedBox(height: 10),
              Text(
                'Your current ladder run will be reset.',
                textAlign: TextAlign.center,
                style: gameTextStyles.body.copyWith(
                  color: AppPalette.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GlossyButton(
                      label: 'CANCEL',
                      minHeight: 42,
                      gradientColors: _secondaryGradient,
                      lipColor: _secondaryLip,
                      onPressed: () => Navigator.pop(dialogContext, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlossyButton.danger(
                      label: 'START NEW',
                      minHeight: 42,
                      onPressed: () => Navigator.pop(dialogContext, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (yes == true && mounted) {
      widget.onNewLadder();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppPalette.backdrop,
    body: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: GameWidget(game: _backdrop)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x440A1620),
                Color(0x550A1620),
                Color(0xD8061E29),
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final compact = box.maxHeight < 500 || box.maxWidth < 860;
              return Column(
                children: [
                  _topControls(compact),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: compact ? 2 : 8,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _heroTitle(compact),
                            SizedBox(height: compact ? 12 : 24),
                            _menuButtons(compact),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _footer(compact),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _topControls(bool compact) => Padding(
    padding: EdgeInsets.fromLTRB(12, compact ? 6 : 10, 12, 0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        GlossyIconButton(
          icon: const Icon(
            Icons.help_outline_rounded,
            color: Colors.white,
            size: 22,
          ),
          tooltip: 'Auction guide',
          onPressed: () => unawaited(
            AuctionGuideDialog.show(
              context,
              activeMode: AuctionGuideMode.monsterDraft,
            ),
          ),
        ),
        const SizedBox(width: 8),
        GlossyIconButton(
          icon: const Icon(
            Icons.settings_rounded,
            color: Colors.white,
            size: 22,
          ),
          tooltip: 'Settings',
          onPressed: () => unawaited(_settings()),
        ),
      ],
    ),
  );

  Widget _heroTitle(bool compact) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElementBadge.icon(GameIconId.gavel, size: compact ? 28 : 40),
            const SizedBox(width: 10),
            OutlinedText(
              text: 'BID TO BRAWL',
              fontSize: compact ? 36 : 54,
              strokeWidth: compact ? 4.0 : 5.2,
              fillColor: AppPalette.goldBright,
              maxLines: 1,
            ),
            const SizedBox(width: 10),
            ElementBadge.icon(GameIconId.key, size: compact ? 28 : 40),
          ],
        ),
      ),
      const SizedBox(height: 4),
      Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: AppPalette.ink.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppPalette.gold.withValues(alpha: 0.8),
            width: 1.4,
          ),
        ),
        child: Text(
          'AUCTION \u2022 DRAFT \u2022 CONQUER',
          style: gameTextStyles.caption.copyWith(
            color: AppPalette.goldBright,
            fontSize: compact ? 10.5 : 12.5,
            letterSpacing: compact ? 2.2 : 3.0,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  ).animate().fadeIn(duration: 280.ms);

  Widget _menuButtons(bool compact) {
    final mainH = compact ? 42.0 : 52.0;
    final subH = compact ? 42.0 : 46.0;
    final gap = compact ? 6.0 : 9.0;
    return SizedBox(
      width: compact ? 268 : 302,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.hasActiveRun) ...[
            GlossyButton.gold(
              label: 'CONTINUE LADDER',
              minHeight: mainH,
              onPressed: widget.onContinue,
            ),
            SizedBox(height: gap),
            GlossyButton(
              label: 'NEW LADDER',
              minHeight: subH,
              gradientColors: _secondaryGradient,
              lipColor: _secondaryLip,
              onPressed: () => unawaited(_newRun()),
            ),
          ] else
            GlossyButton.gold(
              label: 'PLAY LADDER',
              minHeight: compact ? 44 : 54,
              onPressed: widget.onNewLadder,
            ),
          SizedBox(height: gap),
          GlossyButton(
            label: 'LOCAL PVP',
            minHeight: mainH,
            onPressed: widget.onLocalPvp,
          ),
          SizedBox(height: gap),
          GlossyButton(
            label: 'BESTIARIUM',
            minHeight: subH,
            gradientColors: _secondaryGradient,
            lipColor: _secondaryLip,
            onPressed: widget.onOpenCodex,
          ),
        ],
      ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.12),
    );
  }

  Widget _footer(bool compact) {
    final stats = widget.settingsStore;
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 6 : 10, top: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppPalette.ink.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppPalette.glassRim.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          'LADDER WINS: ${stats.ladderWins}  \u2022  '
          'PVP: ${stats.pvpPlayed}  \u2022  v1.0.0',
          style: gameTextStyles.caption.copyWith(
            color: AppPalette.textSecondary,
            fontSize: compact ? 10.5 : 11.5,
          ),
        ),
      ),
    );
  }
}
