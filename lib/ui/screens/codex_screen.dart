import 'dart:async';
import 'dart:math' as math;

import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/overlays/auction_guide_dialogue.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:bid_to_brawl/ui/widgets/skill_card.dart';
import 'package:material_ui/material_ui.dart';

part 'codex_screen_roster.dart';
part 'codex_screen_details.dart';
part 'codex_screen_ledger.dart';

class CodexScreen extends StatefulWidget {
  const CodexScreen({
    super.key,
    required this.gameData,
    required this.settingsStore,
    required this.audioService,
    required this.onBack,
    this.initialLedgerTab = false,
  });

  final GameData gameData;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final VoidCallback onBack;
  final bool initialLedgerTab;

  @override
  State<CodexScreen> createState() => _CodexScreenState();
}

class _CodexScreenState extends State<CodexScreen>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  int _selected = 0;
  int _move = 0;
  int _ledgerSection = 0;

  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (IdleMotion.breathPeriodSec * 1000).round(),
    ),
  )..repeat();

  List<MonsterDef> get monsters => [
    ...widget.gameData.playableMonsters,
    ...widget.gameData.monstersById.values.where((m) => m.isBoss),
  ];

  int get _totalMonsters => monsters.length;

  int get _discoveredMonsters => widget.settingsStore.bossUnlocked
      ? _totalMonsters
      : monsters.where((m) => !m.isBoss).length;

  bool _isWinged(MonsterDef m) =>
      m.id.toLowerCase().contains('luxwing') ||
      m.name.toLowerCase().contains('luxwing');

  @override
  void initState() {
    super.initState();
    _tab = widget.initialLedgerTab ? 1 : 0;
    unawaited(widget.audioService.playMusic(MusicTrack.menu));
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  void _selectMonster(int index) {
    setState(() {
      _selected = index;
      _move = 0;
    });
  }

  void _selectMove(int index) {
    setState(() => _move = index);
  }

  void _selectLedgerSection(int index) {
    setState(() => _ledgerSection = index);
  }

  @override
  Widget build(BuildContext context) {
    final discovered = _discoveredMonsters;
    final total = _totalMonsters;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _back();
        }
      },
      child: Scaffold(
        backgroundColor: AppPalette.backdrop,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppPalette.headerTealTop,
                AppPalette.backdrop,
                AppPalette.ink,
              ],
              stops: [0.0, 0.52, 1.0],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 850;
                return Column(
                  children: [
                    _topBar(compact, discovered, total),
                    Expanded(
                      child: _tab == 0
                          ? (compact
                                ? Column(
                                    children: [
                                      SizedBox(
                                        height: 112,
                                        child: this._roster(horizontal: true),
                                      ),
                                      Expanded(child: this._details(compact: true)),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      SizedBox(
                                        width: (constraints.maxWidth * 0.29)
                                            .clamp(220.0, 320.0),
                                        child: this._roster(),
                                      ),
                                      Expanded(
                                        child: this._details(compact: false),
                                      ),
                                    ],
                                  ))
                          : this._ledger(compact),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(bool compact, int discovered, int total) => Container(
    height: compact ? 58 : 66,
    padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
    decoration: const BoxDecoration(
      color: AppPalette.headerTealBot,
      border: Border(
        bottom: BorderSide(color: AppPalette.gold, width: 2.0),
      ),
    ),
    child: Row(
      children: [
        GlossyIconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: _back,
          tooltip: 'Back',
        ),
        SizedBox(width: compact ? 8 : 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: OutlinedText(
              text: 'BESTIARIUM',
              fontSize: compact ? 20 : 26,
              strokeWidth: 3.0,
              fillColor: AppPalette.goldBright,
              maxLines: 1,
            ),
          ),
        ),
        const Spacer(),
        _tabButton('MONSTERS', 0, compact),
        SizedBox(width: compact ? 6 : 8),
        _tabButton('LEDGER', 1, compact),
        const Spacer(),
        _pill(
          compact ? '$discovered/$total' : '$discovered/$total DISCOVERED',
          bg: AppPalette.ink,
          border: AppPalette.gold,
        ),
        SizedBox(width: compact ? 6 : 8),
        GlossyIconButton(
          icon: const Icon(
            Icons.help_outline_rounded,
            color: Colors.white,
            size: 22,
          ),
          onPressed: () => AuctionGuideDialog.show(context),
          tooltip: 'Auction guide',
        ),
      ],
    ),
  );

  void _back() {
    widget.audioService.playUiClick();
    widget.onBack();
  }

  Widget _tabButton(String label, int index, bool compact) {
    final active = _tab == index;
    return GestureDetector(
      onTap: () {
        if (_tab != index) {
          widget.audioService.playUiClick();
          setState(() => _tab = index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 20,
          vertical: compact ? 7 : 9,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppPalette.ctaGoldTop, AppPalette.ctaGoldBot],
                )
              : null,
          color: active ? null : AppPalette.panelDeep,
          border: Border.all(
            color: active ? AppPalette.ink : AppPalette.glassRim,
            width: active ? 2.2 : 1.4,
          ),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: AppPalette.ctaGoldLip,
                    offset: Offset(0, 2.5),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: gameTextStyles.display.copyWith(
            fontSize: compact ? 13 : 15,
            color: active ? AppPalette.textOnGold : AppPalette.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _pill(
    String text, {
    Color color = AppPalette.goldBright,
    Color bg = AppPalette.panelDeep,
    Color border = AppPalette.glassRim,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: border, width: 1.4),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gameTextStyles.body.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
        fontSize: 10.5,
        letterSpacing: 0.4,
        height: 1.0,
      ),
    ),
  );

}
