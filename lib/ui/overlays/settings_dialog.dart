import 'dart:async';

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/ui/overlays/game_dialog.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SettingsDialog {
  static Future<void> show(
    BuildContext context, {
    required SettingsStore settingsStore,
    required AudioService audioService,
  }) => showDialog<void>(
    context: context,
    barrierColor: AppPalette.ink.withValues(alpha: .72),
    builder: (_) =>
        _SettingsBody(settingsStore: settingsStore, audioService: audioService),
  );
}

class _SettingsBody extends StatefulWidget {
  const _SettingsBody({
    required this.settingsStore,
    required this.audioService,
  });
  final SettingsStore settingsStore;
  final AudioService audioService;
  @override
  State<_SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends State<_SettingsBody> {
  late double music = widget.settingsStore.musicVol;
  late double sfx = widget.settingsStore.sfxVol;
  late bool timer = widget.settingsStore.auctionTimerEnabled;

  @override
  Widget build(BuildContext context) => GameDialog(
    title: 'SETTINGS',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _slider('MUSIC', music, (v) {
          setState(() => music = v);
          unawaited(widget.audioService.setMusicVolume(v));
        }),
        _slider('SFX', sfx, (v) {
          setState(() => sfx = v);
          unawaited(widget.audioService.setSfxVolume(v));
        }),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Auction timer', style: gameTextStyles.body),
          value: timer,
          onChanged: (v) {
            setState(() => timer = v);
            unawaited(widget.settingsStore.setAuctionTimerEnabled(v));
          },
        ),
        const SizedBox(height: 8),
        GlossyButton.gold(
          label: 'DONE',
          minHeight: 42,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );

  Widget _slider(String label, double value, ValueChanged<double> onChanged) =>
      Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(
              label,
              style: gameTextStyles.stat.copyWith(color: AppPalette.goldBright),
            ),
          ),
          Expanded(
            child: Slider(
              value: value.clamp(0.0, 1.0),
              activeColor: AppPalette.gold,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '${(value * 100).round()}%',
              textAlign: TextAlign.right,
              style: gameTextStyles.stat,
            ),
          ),
        ],
      );
}
