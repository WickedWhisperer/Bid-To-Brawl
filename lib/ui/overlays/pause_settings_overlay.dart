import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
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
  late double music = widget.settingsStore.musicVol;
  late double sfx = widget.settingsStore.sfxVol;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0x99000000),
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 620),
          child: Container(
            margin: const EdgeInsets.all(18),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(colorFrame),
              border: Border.all(color: const Color(colorInk), width: 4),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(colorGoldRim),
                  spreadRadius: -5,
                  blurRadius: 0,
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const OutlinedText(text: 'PAUSED', fontSize: 34),
                  const SizedBox(height: 16),
                  _slider(
                    'MUSIC VOLUME',
                    music,
                    (v) => setState(() => music = v),
                    (v) => widget.audioService.setMusicVolume(v),
                  ),
                  _slider(
                    'SFX VOLUME',
                    sfx,
                    (v) => setState(() => sfx = v),
                    (v) => widget.audioService.setSfxVolume(v),
                    finish: () => widget.audioService.playSfx(SfxId.uiClick),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'AUCTION TIMER',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: const Text(
                      '10 second shot clock',
                      style: TextStyle(color: Colors.white70),
                    ),
                    value: widget.settingsStore.auctionTimerEnabled,
                    onChanged: (v) {
                      setState(() {});
                      widget.settingsStore.setAuctionTimerEnabled(v);
                    },
                  ),
                  const SizedBox(height: 12),
                  GlossyButton(
                    label: 'RESUME',
                    minHeight: 52,
                    onPressed: widget.onResume,
                  ),
                  const SizedBox(height: 8),
                  GlossyButton.danger(
                    label: 'FORFEIT',
                    minHeight: 48,
                    onPressed: widget.onForfeit,
                  ),
                  if (kDebugMode && widget.onInstantWin != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: GlossyButton.gold(
                        label: 'DEV: INSTANT WIN',
                        minHeight: 42,
                        onPressed: widget.onInstantWin,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _slider(
    String label,
    double value,
    ValueChanged<double> change,
    ValueChanged<double> save, {
    VoidCallback? finish,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$label  ${(value * 100).round()}%',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      Slider(
        value: value.clamp(0, 1).toDouble(),
        onChanged: (v) {
          change(v);
          save(v);
        },
        onChangeEnd: (v) {
          save(v);
          finish?.call();
        },
        activeColor: const Color(colorPrimaryBlue),
      ),
    ],
  );
}
