import 'dart:async';
import 'dart:math' as math;
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/stage_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/overlays/auction_guide_dialogue.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
part 'ladder_screen_painters.dart';

const List<Offset> _baseIslandCenters = [
  Offset(0.115, 0.56), // Stage 1: Meadow
  Offset(0.335, 0.43), // Stage 2: Tide Arch
  Offset(0.555, 0.55), // Stage 3: Dusk Keep / Rival Squad
  Offset(0.885, 0.38), // Stage 4: Storm Sanctum Boss
];

const Offset _baseGateCenter = Offset(0.720, 0.45);
const List<String> _requiredKeyOrder = ['ember_key', 'tide_key', 'dawn_key'];

part 'ladder_screen_presentation.dart';

class LadderScreen extends StatefulWidget {
  const LadderScreen({
    super.key,
    required this.gameData,
    required this.runState,
    required this.settingsStore,
    required this.audioService,
    required this.onFightStage,
    required this.onStartBountySkirmish,
    required this.onHome,
  });

  final GameData gameData;
  final RunState runState;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final ValueChanged<int> onFightStage;
  final ValueChanged<String> onStartBountySkirmish;
  final VoidCallback onHome;

  @override
  State<LadderScreen> createState() => _LadderScreenState();
}

class _LadderScreenState extends State<LadderScreen>
    with SingleTickerProviderStateMixin {
  late int _selected;
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _selected = widget.runState.stageIndex.clamp(0, 3);
    unawaited(widget.audioService.playMusic(MusicTrack.menu));
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  void _home() {
    widget.audioService.playUiClick();
    widget.onHome();
  }

  void _selectStage(int index) {
    setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.gameData.getStage(_selected);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _home();
        }
      },
      child: Scaffold(
        backgroundColor: AppPalette.backdrop,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxHeight < 500 || constraints.maxWidth < 900;
            return Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(child: _MapSky(animation: _ambient)),
                SafeArea(
                  child: Column(
                    children: [
                      _header(compact),
                      Expanded(child: _map(compact)),
                      _dock(compact, selected),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _settings() {
    var musicVol = widget.settingsStore.musicVol;
    var sfxVol = widget.settingsStore.sfxVol;
    return showDialog<void>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.72),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => Dialog(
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
                  text: 'SETTINGS',
                  fontSize: 23,
                  strokeWidth: 3,
                  fillColor: AppPalette.goldBright,
                  maxLines: 1,
                ),
                const SizedBox(height: 12),
                _settingSlider('MUSIC', musicVol, (v) {
                  refresh(() => musicVol = v);
                  unawaited(widget.audioService.setMusicVolume(v));
                }),
                _settingSlider('SFX', sfxVol, (v) {
                  refresh(() => sfxVol = v);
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
      ),
    );
  }

  Widget _settingSlider(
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

  Future<void> _dev() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppPalette.panelBase,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      side: BorderSide(color: AppPalette.gold, width: 2),
    ),
    builder: (context) => Wrap(
      children: [
        ListTile(
          leading: const Icon(Icons.savings_rounded, color: AppPalette.gold),
          title: Text(
            '+500G',
            style: gameTextStyles.body.copyWith(color: AppPalette.textPrimary),
          ),
          onTap: () {
            widget.runState.p1Gold += 500;
            setState(() {});
            Navigator.pop(context);
          },
        ),
        ListTile(
          leading: const Icon(Icons.vpn_key_rounded, color: AppPalette.gold),
          title: Text(
            'Unlock All 3 Keys',
            style: gameTextStyles.body.copyWith(color: AppPalette.textPrimary),
          ),
          onTap: () {
            widget.runState.ownedKeyIds.addAll(RunState.requiredKeyIds);
            setState(() {});
            Navigator.pop(context);
          },
        ),
        ListTile(
          leading: const Icon(
            Icons.healing_rounded,
            color: AppPalette.ctaGreenTop,
          ),
          title: Text(
            'Full Heal Squad',
            style: gameTextStyles.body.copyWith(color: AppPalette.textPrimary),
          ),
          onTap: () {
            for (final id in widget.runState.p1TeamIds) {
              widget.runState.monsterCurrentHp.remove(id);
            }
            setState(() {});
            Navigator.pop(context);
          },
        ),
      ],
    ),
  );
}

