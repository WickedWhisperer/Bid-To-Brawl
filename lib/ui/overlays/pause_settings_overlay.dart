import 'dart:async';

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class PauseSettingsOverlay extends StatefulWidget {
  const PauseSettingsOverlay({
    super.key,
    required this.settingsStore,
    required this.audioService,
    required this.onResume,
    required this.onForfeit,
    this.onInstantWin,
  });

  final SettingsStore settingsStore;
  final AudioService audioService;
  final VoidCallback onResume;
  final VoidCallback onForfeit;
  final VoidCallback? onInstantWin;

  @override
  State<PauseSettingsOverlay> createState() => _PauseSettingsOverlayState();
}

class _PauseSettingsOverlayState extends State<PauseSettingsOverlay> {
  late double _music;
  late double _sfx;
  late bool _auctionTimer;

  @override
  void initState() {
    super.initState();
    _music = widget.settingsStore.musicVol;
    _sfx = widget.settingsStore.sfxVol;
    _auctionTimer = widget.settingsStore.auctionTimerEnabled;
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xB806121A),
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 18),
                  padding: const EdgeInsets.fromLTRB(18, 30, 18, 18),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.panelDeep,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: AppPalette.ink, width: 2.0),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _slider(
                              label: 'MUSIC',
                              value: _music,
                              onChanged: (v) {
                                setState(() => _music = v);
                                unawaited(
                                  widget.audioService.setMusicVolume(v),
                                );
                              },
                              onChangeEnd: (v) {
                                unawaited(
                                  widget.audioService.setMusicVolume(v),
                                );
                              },
                            ),
                            _slider(
                              label: 'SFX',
                              value: _sfx,
                              onChanged: (v) {
                                setState(() => _sfx = v);
                                unawaited(widget.audioService.setSfxVolume(v));
                              },
                              onChangeEnd: (v) {
                                unawaited(widget.audioService.setSfxVolume(v));
                                unawaited(
                                  widget.audioService.playSfx(SfxId.uiClick),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: AppPalette.panelDeep,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: AppPalette.ink, width: 2.0),
                        ),
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          activeTrackColor: AppPalette.ctaGreenTop,
                          activeThumbColor: AppPalette.textPrimary,
                          inactiveTrackColor: AppPalette.lockedLip,
                          inactiveThumbColor: AppPalette.glassRim,
                          title: Text(
                            'Auction timer',
                            style: gameTextStyles.body.copyWith(
                              color: AppPalette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            '10-second shot clock',
                            style: gameTextStyles.body.copyWith(
                              color: AppPalette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          value: _auctionTimer,
                          onChanged: (value) {
                            setState(() => _auctionTimer = value);
                            unawaited(
                              widget.settingsStore.setAuctionTimerEnabled(
                                value,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: GlossyButton.danger(
                              label: 'FORFEIT',
                              minHeight: 46,
                              onPressed: widget.onForfeit,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlossyButton.gold(
                              label: 'RESUME',
                              minHeight: 46,
                              onPressed: widget.onResume,
                            ),
                          ),
                        ],
                      ),
                      if (kDebugMode && widget.onInstantWin != null) ...[
                        const SizedBox(height: 8),
                        GlossyButton.steel(
                          label: 'DEV: INSTANT WIN',
                          minHeight: 42,
                          onPressed: widget.onInstantWin,
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppPalette.headerTealTop,
                          AppPalette.headerTealBot,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppPalette.gold, width: 2.5),
                      boxShadow: const [
                        BoxShadow(
                          color: AppPalette.ink,
                          offset: Offset(0, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: const OutlinedText(
                      text: 'PAUSED',
                      fontSize: 24,
                      strokeWidth: 3,
                      fillColor: AppPalette.goldBright,
                      maxLines: 1,
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: -12,
                  child: GlossyIconButton.close(
                    tooltip: 'Resume',
                    size: 36,
                    onPressed: widget.onResume,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _slider({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    required ValueChanged<double> onChangeEnd,
  }) {
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    return Row(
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
            inactiveColor: AppPalette.panelLift,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(
            '$pct%',
            textAlign: TextAlign.right,
            style: gameTextStyles.stat.copyWith(
              color: AppPalette.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ),
      ],
    );
  }
}
