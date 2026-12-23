import 'dart:async';
import 'dart:math' as math;

import 'package:bid_to_brawl/auction/ai_bidder.dart';
import 'package:bid_to_brawl/auction/auction_engine.dart';
import 'package:bid_to_brawl/auction/auction_event.dart';
import 'package:bid_to_brawl/auction/auction_models.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/run_state.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/item_def.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/overlays/auction_guide_dialogue.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/gavel_timer.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

class AuctionScreen extends StatefulWidget {
  const AuctionScreen({
    super.key,
    required this.engine,
    required this.gameData,
    required this.settingsStore,
    required this.audioService,
    required this.runState,
    this.isLocalPvp = false,
    this.aiPersonality = AiBidderPersonality.broker,
    this.onAuctionFinished,
    this.onExitToMenu,
  });

  final AuctionEngine engine;
  final GameData gameData;
  final SettingsStore settingsStore;
  final AudioService audioService;
  final RunState runState;
  final bool isLocalPvp;
  final AiBidderPersonality aiPersonality;
  final void Function(AuctionSummary summary)? onAuctionFinished;
  final VoidCallback? onExitToMenu;

  @override
  State<AuctionScreen> createState() => _AuctionScreenState();
}

class _AuctionScreenState extends State<AuctionScreen> {
  static const _blue = AppPalette.ctaBlueTop;
  static const _red = AppPalette.ctaRedTop;
  static const _gold = AppPalette.gold;
  static const _panel = AppPalette.panelDeep;
  static const _ink = AppPalette.ink;

  late final AIBidder _ai;
  Timer? _timer;
  int _seconds = 10;
  int _flowGeneration = 0;
  bool _busy = false;
  bool _modalOpen = false;
  bool _summaryApplied = false;
  bool _guideScheduled = false;
  bool _aiThinking = false;
  String? _stamp;
  AuctionSummary? _summary;

  AuctionEngine get engine => widget.engine;
  bool get _timerEnabled => widget.settingsStore.auctionTimerEnabled;
  bool get _humanTurn =>
      engine.activeBidderId != null &&
      engine.bidder(engine.activeBidderId!).isHuman;
  AuctionGuideMode get _guideMode => switch (engine.mode) {
    AuctionMode.monsterDraft => AuctionGuideMode.monsterDraft,
    AuctionMode.pvpBonusLot => AuctionGuideMode.pvpBonusLot,
    AuctionMode.intermission ||
    AuctionMode.keyReauction => AuctionGuideMode.intermission,
  };

  @override
  void initState() {
    super.initState();
    _ai = AIBidder(
      engine.mode == AuctionMode.monsterDraft && !widget.isLocalPvp
          ? (math.Random().nextBool()
                ? AiBidderPersonality.aggressive
                : AiBidderPersonality.bargain)
          : widget.aiPersonality,
    );
    unawaited(widget.audioService.playMusic(MusicTrack.auction));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _enqueue(engine.startAuction());
      if (!_guideScheduled && !widget.settingsStore.auctionGuideSeen) {
        _guideScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showGuide();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        _confirmExit();
      }
    },
    child: Scaffold(
      backgroundColor: AppPalette.backdrop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _HallBackdrop(),
          SafeArea(
            child: Column(
              children: [
                _header(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(280.0, box.maxHeight - 16),
                          maxHeight: math.max(280.0, box.maxHeight - 16),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 6, child: _showcase()),
                            const SizedBox(width: 12),
                            Expanded(flex: 4, child: _statusPanel()),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _actionDock(),
              ],
            ),
          ),
          if (_summary case final summary?) _summaryDialog(summary),
        ],
      ),
    ),
  );

  Widget _header() {
    final lot = engine.currentLot;
    final p1 = engine.bidder('p1');
    final p2 = engine.bidder('p2');
    final mode = switch (engine.mode) {
      AuctionMode.monsterDraft => 'MONSTER DRAFT',
      AuctionMode.intermission => 'INTERMISSION AUCTION',
      AuctionMode.keyReauction => 'KEY RE-AUCTION',
      AuctionMode.pvpBonusLot => 'BONUS RUNE LOT',
    };
    final p1Active = engine.activeBidderId == 'p1';
    final p2Active = engine.activeBidderId == 'p2';
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppPalette.headerTealTop, AppPalette.headerTealBot],
        ),
        border: Border(bottom: BorderSide(color: AppPalette.gold, width: 2.2)),
      ),
      child: Row(
        children: [
          Flexible(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: OutlinedText(
                    text: mode,
                    fontSize: 17,
                    maxLines: 1,
                    textAlign: TextAlign.left,
                  ),
                ),
                _pill(
                  lot == null
                      ? 'AUCTION COMPLETE'
                      : 'LOT ${engine.currentLotIndex + 1}/'
                            '${engine.lots.length}',
                  AppPalette.goldBright,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(flex: 4, child: _bidderPlaque(p1, _blue, p1Active, true)),
          const SizedBox(width: 6),
          Expanded(flex: 4, child: _bidderPlaque(p2, _red, p2Active, false)),
          const SizedBox(width: 6),
          if (_timerEnabled)
            GavelTimer(
              remainingSeconds: _seconds,
              isActive: _humanTurn && !_busy,
              isPaused: _modalOpen,
              size: 52,
            )
          else
            _pill('NO TIMER', AppPalette.textSecondary),
          const SizedBox(width: 5),
          GlossyIconButton(
            icon: const Text(
              '?',
              style: TextStyle(
                color: AppPalette.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            tooltip: 'Auction guide',
            onPressed: _showGuide,
            size: 42,
          ),
          const SizedBox(width: 4),
          GlossyIconButton(
            icon: const Icon(
              Icons.close,
              color: AppPalette.textPrimary,
              size: 22,
            ),
            tooltip: 'Exit auction',
            onPressed: _confirmExit,
            size: 42,
            gradientColors: const [
              AppPalette.ctaRedTop,
              AppPalette.ctaRedBot,
            ],
            lipColor: AppPalette.ctaRedLip,
          ),
        ],
      ),
    );
  }

  Widget _bidderPlaque(
    BidderState bidder,
    Color accent,
    bool active,
    bool showReserve,
  ) {
    final cap = showReserve && engine.mode == AuctionMode.monsterDraft
        ? engine.maxAllowedBid(bidder.id)
        : null;
    return AnimatedContainer(
      duration: 180.ms,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppPalette.goldBright : accent,
          width: active ? 2.2 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: _ink,
            offset: Offset(0, active ? 2.5 : 1.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  bidder.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Row(
                  children: [
                    ElementBadge.icon(GameIconId.coin, size: 16),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        bidder.gold >= 9000 ? '\u221E' : '${bidder.gold}G',
                        style: const TextStyle(
                          color: AppPalette.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (engine.mode == AuctionMode.monsterDraft)
                      Text(
                        '  ${3 - bidder.slotsNeeded}/3',
                        style: const TextStyle(
                          color: AppPalette.textMuted,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
                if (cap != null)
                  Text(
                    'MAX BID: ${cap}G',
                    style: const TextStyle(
                      color: AppPalette.goldBright,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _showcase() {
    final lot = engine.currentLot;
    if (lot == null) {
      return _framed(
        const Center(
          child: Text(
            'All lots settled',
            style: TextStyle(color: AppPalette.textSecondary),
          ),
        ),
      );
    }
    return _framed(
      LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: lot.monsterDef != null
                    ? _monsterShowcase(lot.monsterDef!)
                    : _itemShowcase(lot),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _monsterShowcase(MonsterDef monster) {
    final moves = widget.gameData.getMovesForMonster(monster);
    final hpRatio = (monster.hp / math.max(420, monster.hp)).clamp(0.0, 1.0);
    final atkRatio = (monster.atk / math.max(180, monster.atk)).clamp(0.0, 1.0);
    final spdRatio = (monster.spd / math.max(150, monster.spd)).clamp(0.0, 1.0);
    final stamRatio = (monster.stam / math.max(100, monster.stam)).clamp(
      0.0,
      1.0,
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 175,
          width: 190,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                Color(monster.element.colorHex).withValues(alpha: .38),
                AppPalette.panelLift.withValues(alpha: .28),
                const Color(0x00000000),
              ],
            ),
            border: Border.all(
              color: AppPalette.gold.withValues(alpha: .78),
              width: 2.2,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.circle,
                size: 145,
                color: Color(monster.element.colorHex).withValues(alpha: .16),
              ),
              Image.asset(
                monster.spritePath,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => ElementBadge.element(
                  monster.element,
                  size: 86,
                  framed: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        OutlinedText(
          text: monster.name.toUpperCase(),
          fontSize: 30,
          maxLines: 1,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElementBadge.element(monster.element, size: 22),
            const SizedBox(width: 5),
            _pill(monster.role.toUpperCase(), Color(monster.element.colorHex)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 5,
          alignment: WrapAlignment.center,
          children: [
            _stat('HP', '${monster.hp}', hpRatio),
            _stat('ATK', '${monster.atk}', atkRatio),
            _stat('SPD', '${monster.spd}', spdRatio),
            _stat('STAM', '${monster.stam}', stamRatio),
          ],
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          alignment: WrapAlignment.center,
          children: moves
              .take(4)
              .map(
                (move) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Color(move.element.colorHex)
                          .withValues(alpha: .85),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElementBadge.element(move.element, size: 15),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 106),
                        child: Text(
                          move.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppPalette.textPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        move.statusType?.name.toUpperCase() ??
                            '${(move.powerMult * 100).round()}%',
                        style: const TextStyle(
                          color: AppPalette.goldBright,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _itemShowcase(AuctionLot lot) {
    final item = lot.itemDef!;
    final icon = item.kind == ItemKind.sanctumKey
        ? GameIconId.key
        : item.kind == ItemKind.rune
        ? GameIconId.empower
        : GameIconId.coin;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppPalette.panelBase,
            border: Border.all(color: _gold, width: 3),
            boxShadow: const [
              BoxShadow(color: _ink, offset: Offset(0, 4), blurRadius: 0),
            ],
          ),
          child: Center(
            child: Image.asset(
              item.iconPath,
              width: 86,
              height: 86,
              errorBuilder: (_, __, ___) =>
                  ElementBadge.icon(icon, size: 78, framed: true),
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedText(text: item.name.toUpperCase(), fontSize: 28, maxLines: 1),
        _pill(item.statTag, AppPalette.goldBright),
        const SizedBox(height: 7),
        Text(
          item.description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppPalette.textSecondary,
            fontSize: 12,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 7),
        if (lot.isRequiredKey)
          _pill('REQUIRED FOR BOSS GATE', AppPalette.ctaRedTop),
      ],
    );
  }

  Widget _stat(String label, String value, double fill) => SizedBox(
    width: 108,
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppPalette.textMuted,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: AppPalette.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: fill,
            minHeight: 5,
            backgroundColor: _ink,
            color: _gold,
          ),
        ),
      ],
    ),
  );

  Widget _statusPanel() {
    final lot = engine.currentLot;
    final leader = engine.currentHighBidderId;
    final activeId = engine.activeBidderId;
    final activeName = activeId == null
        ? 'AUCTION ENDED'
        : engine.bidder(activeId).isHuman
        ? (activeId == 'p1' ? "PLAYER 1'S TURN" : "PLAYER 2'S TURN")
        : 'RIVAL THINKING\u2026';
    final accent = activeId == 'p2' ? _red : _blue;
    return _framed(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppPalette.gold, width: 1.8),
            ),
            child: Column(
              children: [
                Text(
                  leader == null ? 'OPENING BID' : 'CURRENT HIGH BID',
                  style: const TextStyle(
                    color: AppPalette.textMuted,
                    fontSize: 11,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                OutlinedText(
                  text: leader == null
                      ? 'OPEN: ${lot?.startingBid ?? 0}G'
                      : '${engine.currentHighBid}G',
                  fontSize: 36,
                  fillColor: AppPalette.goldBright,
                  maxLines: 1,
                ),
                if (leader != null)
                  Text(
                    'LED BY ${engine.bidder(leader).name.toUpperCase()}',
                    style: TextStyle(
                      color: leader == 'p1' ? _blue : _red,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                const SizedBox(height: 5),
                _pill(activeName, accent),
              ],
            ),
          ),
          if (engine.mode == AuctionMode.monsterDraft) ...[
            const SizedBox(height: 8),
            _squads(),
          ],
          if (_stamp != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child:
                    OutlinedText(
                          text: _stamp!,
                          fontSize: 24,
                          fillColor: _stamp == 'UNSOLD'
                              ? _red
                              : AppPalette.goldBright,
                          maxLines: 1,
                        )
                        .animate(key: ValueKey(_stamp))
                        .scale(
                          begin: const Offset(1.4, 1.4),
                          duration: 180.ms,
                          curve: Curves.easeOutBack,
                        )
                        .fadeIn(duration: 130.ms),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(child: _logPanel()),
        ],
      ),
    );
  }

  Widget _squads() => Row(
    children: [
      Expanded(child: _squad(engine.bidder('p1'), _blue)),
      const SizedBox(width: 6),
      Expanded(child: _squad(engine.bidder('p2'), _red)),
    ],
  );

  Widget _squad(BidderState bidder, Color accent) {
    final defs = [
      for (final id in bidder.wonLotIds)
        for (final lot in engine.lots)
          if (lot.id == id && lot.monsterDef != null) lot.monsterDef!,
    ];
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: .7)),
      ),
      child: Column(
        children: [
          Text(
            bidder.id == 'p1' ? 'P1 SQUAD' : 'RIVAL SQUAD',
            style: TextStyle(
              color: accent,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(
              3,
              (i) => Container(
                width: 35,
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _ink,
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: .5)),
                ),
                child: i < defs.length
                    ? ElementBadge.element(defs[i].element, size: 23)
                    : const Text(
                        '\u00B7',
                        style: TextStyle(
                          color: AppPalette.textMuted,
                          fontSize: 20,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logPanel() => GestureDetector(
    onTap: _showFullLog,
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BID LOG',
            style: TextStyle(
              color: AppPalette.goldBright,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              reverse: true,
              children: engine.logEntries.reversed
                  .take(4)
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        entry.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: entry.bidderId == 'p1'
                              ? _blue
                              : entry.bidderId == 'p2'
                              ? _red
                              : AppPalette.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _actionDock() {
    final human = _humanTurn && !_busy && !_modalOpen && _summary == null;
    final id = engine.activeBidderId;
    final valid = id == null ? <int>[] : engine.validBidAmounts(id);
    final buttons = <Widget>[];
    if (engine.currentLot != null) {
      if (engine.currentHighBidderId == null) {
        final opening = valid.isNotEmpty
            ? valid.first
            : engine.currentLot!.startingBid;
        buttons.add(
          _dockButton(
            'BID ${opening}G',
            () => _actBid(opening),
            enabled: human && valid.contains(opening),
            gold: true,
          ),
        );
      } else {
        for (final amount in valid) {
          final delta = amount - engine.currentHighBid;
          buttons.add(
            _dockButton(
              '+$delta (${amount}G)',
              () => _actBid(amount),
              enabled: human,
              gold: delta == 100,
            ),
          );
        }
      }
      buttons.add(_dockButton('PASS', _pass, enabled: human, danger: true));
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 6),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppPalette.dockTrayTop, AppPalette.dockTrayBot],
        ),
        border: Border(top: BorderSide(color: AppPalette.gold, width: 2.2)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: buttons
              .map(
                (button) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: button,
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _dockButton(
    String label,
    VoidCallback onTap, {
    required bool enabled,
    bool gold = false,
    bool danger = false,
  }) {
    final onLocked = enabled
        ? null
        : () => widget.audioService.playSfx(SfxId.uiLocked);
    if (gold) {
      return GlossyButton.gold(
        label: label,
        silent: true,
        onPressed: enabled ? onTap : null,
        onDisabledTap: onLocked,
        minHeight: 42,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      );
    }
    if (danger) {
      return GlossyButton.danger(
        label: label,
        silent: true,
        onPressed: enabled ? onTap : null,
        onDisabledTap: onLocked,
        minHeight: 42,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      );
    }
    return GlossyButton(
      label: label,
      silent: true,
      onPressed: enabled ? onTap : null,
      onDisabledTap: onLocked,
      minHeight: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    );
  }

  Widget _summaryDialog(AuctionSummary summary) {
    final won = summary.results.where((r) => r.winnerId == 'p1').toList();
    final missed = summary.missedKeyIds;
    final title = switch (engine.mode) {
      AuctionMode.monsterDraft =>
        widget.isLocalPvp ? 'DRAFT COMPLETE' : 'TEAM READY',
      AuctionMode.intermission => 'INTERMISSION SETTLED',
      AuctionMode.keyReauction => 'KEY RE-AUCTION',
      AuctionMode.pvpBonusLot => 'BONUS LOT SETTLED',
    };
    final cta = switch (engine.mode) {
      AuctionMode.monsterDraft =>
        widget.isLocalPvp ? 'BONUS RUNE LOT' : 'ENTER STAGE 1',
      AuctionMode.intermission ||
      AuctionMode.keyReauction => 'CONTINUE TO LADDER',
      AuctionMode.pvpBonusLot => 'START PVP BATTLE',
    };
    return Positioned.fill(
      child: Material(
        color: AppPalette.ink.withValues(alpha: 0.78),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppPalette.panelLift, AppPalette.panelBase],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppPalette.gold, width: 3),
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
                    OutlinedText(text: title, fontSize: 32),
                    const SizedBox(height: 8),
                    if (won.isEmpty)
                      const Text(
                        'No lots won this time.',
                        style: TextStyle(color: AppPalette.textSecondary),
                      ),
                    ...won.map(_wonLine),
                    const SizedBox(height: 7),
                    Text(
                      'HIGHEST P1 BID  ${summary.highestBidPaid}G  \u2022  '
                      'BALANCE  ${engine.bidder('p1').gold}G',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppPalette.goldBright,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (missed.isNotEmpty)
                      ...missed.map(
                        (id) => Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _pill(
                            'MISSED '
                            '${widget.gameData.itemsById[id]?.name ?? id} '
                            '\u2014 CLEAR BOUNTY SKIRMISH (+200G) TO '
                            'RE-AUCTION IT!',
                            _red,
                            maxLines: 2,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: GlossyButton.gold(
                        label: cta,
                        onPressed: () {
                          widget.onAuctionFinished?.call(summary);
                          if (widget.onAuctionFinished == null) {
                            _routeExit();
                          }
                        },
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
  }

  Widget _wonLine(AuctionBidResult result) {
    final lot = result.lot;
    final element = lot.monsterDef?.element;
    final icon = lot.itemDef?.kind == ItemKind.sanctumKey
        ? GameIconId.key
        : lot.itemDef?.kind == ItemKind.rune
        ? GameIconId.empower
        : GameIconId.coin;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (element != null)
            ElementBadge.element(element, size: 22)
          else
            ElementBadge.icon(icon, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              lot.displayName,
              style: const TextStyle(
                color: AppPalette.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            '${result.winningBid}G',
            style: const TextStyle(
              color: AppPalette.goldBright,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _framed(Widget child) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppPalette.panelBase.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppPalette.gold, width: 2.5),
      boxShadow: const [
        BoxShadow(color: AppPalette.ink, offset: Offset(0, 4), blurRadius: 0),
      ],
    ),
    child: Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.glassRim, width: 1.4),
      ),
      child: child,
    ),
  );

  Widget _pill(String text, Color color, {int maxLines = 1}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .17),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: .8)),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color,
        fontSize: 9,
        fontWeight: FontWeight.w900,
        letterSpacing: .4,
      ),
    ),
  );

  void _enqueue(List<AuctionEvent> events) {
    if (!mounted || events.isEmpty) {
      return;
    }
    final token = _flowGeneration;
    unawaited(_processEvents(events, token));
  }

  Future<void> _processEvents(List<AuctionEvent> events, int token) async {
    if (_busy) {
      await _waitUntilIdle(token);
      if (!_valid(token)) {
        return;
      }
    }
    _busy = true;
    _cancelTimer();
    if (mounted) {
      setState(() {});
    }
    for (final event in events) {
      if (!_valid(token)) {
        return;
      }
      if (event is LotOpened) {
        _stamp = null;
        _seconds = 10;
        if (mounted) {
          setState(() {});
        }
      }
      if (event is BidPlaced) {
        unawaited(widget.audioService.playSfx(SfxId.bidPlace));
        if (mounted) {
          setState(() {});
        }
      }
      if (event is BidderPassed) {
        unawaited(widget.audioService.playSfx(SfxId.bidPass));
      }
      if (event is GoingWarning) {
        _stamp = event.step == 1 ? 'GOING ONCE!' : 'GOING TWICE!';
        if (mounted) {
          setState(() {});
        }
        await _wait(380, token);
      }
      if (event is LotSold) {
        _stamp = 'SOLD!';
        await _stampBeat(token, playGavel: true);
      }
      if (event is LotAutoAssigned) {
        _stamp = 'AUTO-ASSIGNED!';
        await _stampBeat(token, playGavel: false);
      }
      if (event is LotUnsold) {
        _stamp = 'UNSOLD';
        await _stampBeat(token, playGavel: false);
      }
      if (event is AuctionFinished) {
        _applySummary(event.summary);
        if (mounted) {
          setState(() {});
        }
      }
      if (event is LotOpened && mounted) {
        setState(() {});
      }
    }
    if (!_valid(token)) {
      return;
    }
    _busy = false;
    if (mounted) {
      setState(() {});
    }
    _resumeTurn(token);
  }

  Future<void> _stampBeat(int token, {required bool playGavel}) async {
    if (playGavel) {
      unawaited(widget.audioService.playSfx(SfxId.gavelSlam));
    }
    if (mounted) {
      setState(() {});
    }
    await _wait(650, token);
  }

  Future<void> _wait(int milliseconds, int token) async {
    var remaining = milliseconds;
    while (remaining > 0 && _valid(token)) {
      if (_modalOpen) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      } else {
        final step = math.min(50, remaining);
        await Future<void>.delayed(Duration(milliseconds: step));
        remaining -= step;
      }
    }
  }

  Future<void> _waitUntilIdle(int token) async {
    while (_busy && _valid(token)) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  bool _valid(int token) => mounted && token == _flowGeneration;

  void _resumeTurn(int token) {
    if (!_valid(token) || engine.isFinished || _summary != null || _modalOpen) {
      return;
    }
    if (_humanTurn) {
      _seconds = 10;
      if (_timerEnabled) {
        _startTimer();
      }
    } else if (!_aiThinking) {
      _aiThinking = true;
      unawaited(_runAi(token));
    }
  }

  void _startTimer() {
    _cancelTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _modalOpen || _busy || !_humanTurn) {
        return;
      }
      if (_seconds <= 1) {
        _seconds = 0;
        _cancelTimer();
        if (mounted) {
          setState(() {});
        }
        unawaited(widget.audioService.playSfx(SfxId.gavelSlam));
        _enqueue(engine.handleTimeout());
      } else {
        _seconds--;
        if (mounted) {
          setState(() {});
        }
      }
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _runAi(int token) async {
    final id = engine.activeBidderId;
    if (id == null || engine.bidder(id).isHuman || !_valid(token)) {
      _aiThinking = false;
      return;
    }
    final delay = 650 + math.Random().nextInt(201);
    await _wait(delay, token);
    if (!_valid(token) || _modalOpen || _busy || engine.activeBidderId != id) {
      _aiThinking = false;
      if (_valid(token)) {
        _resumeTurn(token);
      }
      return;
    }
    _aiThinking = false;
    final action = _ai.chooseAction(engine, id);
    _enqueue(
      action.isPass ? engine.pass(id) : engine.placeBid(id, action.bidAmount!),
    );
  }

  void _actBid(int amount) {
    final id = engine.activeBidderId;
    if (id == null || _busy || _modalOpen) {
      return;
    }
    _cancelTimer();
    _enqueue(engine.placeBid(id, amount));
  }

  void _pass() {
    final id = engine.activeBidderId;
    if (id == null || _busy || _modalOpen) {
      return;
    }
    _cancelTimer();
    _enqueue(engine.pass(id));
  }

  void _applySummary(AuctionSummary summary) {
    if (_summaryApplied) {
      return;
    }
    _summaryApplied = true;
    final run = widget.runState;
    if (summary.mode == AuctionMode.monsterDraft) {
      final p1 = summary.results
          .where((r) => r.winnerId == 'p1')
          .map((r) => r.lot.id)
          .toList();
      final p2 = summary.results
          .where((r) => r.winnerId == 'p2')
          .map((r) => r.lot.id)
          .toList();
      run.p1TeamIds
        ..clear()
        ..addAll(p1);
      run.p2TeamIds
        ..clear()
        ..addAll(p2);
      run.p1Gold = engine.bidder('p1').gold;
      run.p2Gold = engine.bidder('p2').gold;
      run.monsterCurrentHp.clear();
      run.mode = widget.isLocalPvp ? RunMode.localPvp : RunMode.ladder;
      run.rivalDraftedIds
        ..clear()
        ..addAll(widget.isLocalPvp ? const <String>[] : p2);
    } else if (summary.mode == AuctionMode.intermission) {
      run.p1Gold = engine.bidder('p1').gold;
      for (final id in summary.wonKeyIds) {
        run.ownedKeyIds.add(id);
        run.missedKeyIds.remove(id);
      }
      for (final id in summary.missedKeyIds) {
        run.missedKeyIds.add(id);
      }
      for (final id in summary.wonRuneIds) {
        final item = widget.gameData.itemsById[id];
        if (item != null) {
          run.applyRune(item);
        }
      }
      for (final id in summary.wonConsumableIds) {
        final item = widget.gameData.itemsById[id];
        if (item != null) {
          _applyConsumable(item);
        }
      }
    } else if (summary.mode == AuctionMode.keyReauction) {
      run.p1Gold = engine.bidder('p1').gold;
      for (final result in summary.results.where((r) => r.lot.isRequiredKey)) {
        if (result.winnerId == 'p1') {
          run.ownedKeyIds.add(result.lot.id);
          run.missedKeyIds.remove(result.lot.id);
        } else {
          run.missedKeyIds.add(result.lot.id);
        }
      }
    }
    if (summary.mode != AuctionMode.pvpBonusLot) {
      run.lastAuctionLog
        ..clear()
        ..addAll(summary.logEntries.map((e) => e.message));
      run.notifyAuctionStateChanged();
    }
    unawaited(
      widget.settingsStore.setHighestBidPaid(
        math.max(widget.settingsStore.highestBidPaid, summary.highestBidPaid),
      ),
    );
    unawaited(
      widget.settingsStore.setRecentAuctionLogs(
        summary.logEntries.map((e) => e.message).toList(),
      ),
    );
    _summary = summary;
    _busy = false;
    _cancelTimer();
  }

  void _applyConsumable(ItemDef item) {
    final run = widget.runState;
    for (final id in run.p1TeamIds) {
      final monster = widget.gameData.monstersById[id];
      if (monster == null) {
        continue;
      }
      final current = run.monsterCurrentHp[id] ?? monster.hp;
      final amount = item.id == 'war_banner'
          ? monster.hp
          : (monster.hp * item.value).round();
      run.monsterCurrentHp[id] = (current + amount).clamp(1, monster.hp);
    }
    if (item.id == 'war_banner') {
      run.permAtkBonus += item.value;
    }
  }

  void _showGuide() {
    if (_modalOpen || !mounted) {
      return;
    }
    _modalOpen = true;
    _cancelTimer();
    if (mounted) {
      setState(() {});
    }
    unawaited(
      AuctionGuideDialog.show(
        context,
        activeMode: _guideMode,
        onOpen: () {
          _modalOpen = true;
          _cancelTimer();
        },
        onClose: () {
          if (!mounted) {
            return;
          }
          _modalOpen = false;
          unawaited(widget.settingsStore.setAuctionGuideSeen(true));
          setState(() {});
          _resumeTurn(_flowGeneration);
        },
      ),
    );
  }

  Future<void> _confirmExit() async {
    if (_modalOpen || !mounted) {
      return;
    }
    _modalOpen = true;
    _cancelTimer();
    setState(() {});
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.78),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppPalette.panelBase,
        title: const Text(
          'LEAVE AUCTION?',
          style: TextStyle(
            color: AppPalette.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: const Text(
          'Your current auction will end if you leave.',
          style: TextStyle(color: AppPalette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('KEEP BIDDING'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('LEAVE'),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    _modalOpen = false;
    setState(() {});
    if (shouldExit == true) {
      _routeExit();
    } else {
      _resumeTurn(_flowGeneration);
    }
  }

  void _routeExit() {
    _flowGeneration++;
    _cancelTimer();
    if (widget.onExitToMenu != null) {
      widget.onExitToMenu!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _showFullLog() async {
    _modalOpen = true;
    _cancelTimer();
    await showDialog<void>(
      context: context,
      barrierColor: AppPalette.ink.withValues(alpha: 0.78),
      builder: (c) => AlertDialog(
        backgroundColor: AppPalette.panelBase,
        title: const Text(
          'AUCTION LOG',
          style: TextStyle(color: AppPalette.textPrimary),
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: engine.logEntries
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        e.message,
                        style: const TextStyle(color: AppPalette.textSecondary),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    _modalOpen = false;
    setState(() {});
    _resumeTurn(_flowGeneration);
  }

  @override
  void dispose() {
    _flowGeneration++;
    _cancelTimer();
    super.dispose();
  }
}

class _HallBackdrop extends StatelessWidget {
  const _HallBackdrop();

  @override
  Widget build(BuildContext context) => const CustomPaint(
    foregroundPainter: _HallPainter(),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppPalette.headerTealTop,
            AppPalette.panelBase,
            AppPalette.backdrop,
          ],
        ),
      ),
    ),
  );
}

class _HallPainter extends CustomPainter {
  const _HallPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader =
          const RadialGradient(
            colors: [Color(0x55FFE47A), Color(0x00FFE47A)],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .5, size.height * .22),
              radius: size.width * .65,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);
    final arch = Paint()
      ..color = const Color(0x1EFFE47A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var i = 0; i < 3; i++) {
      final rect = Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .5),
        width: size.width * (.34 + i * .16),
        height: size.height * (1.2 + i * .2),
      );
      canvas.drawArc(rect, math.pi, math.pi, false, arch);
    }
  }

  @override
  bool shouldRepaint(covariant _HallPainter oldDelegate) => false;
}
