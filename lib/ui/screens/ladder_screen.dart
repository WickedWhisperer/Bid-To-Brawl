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

const List<Offset> _baseIslandCenters = [
  Offset(0.115, 0.56), // Stage 1: Meadow
  Offset(0.335, 0.43), // Stage 2: Tide Arch
  Offset(0.555, 0.55), // Stage 3: Dusk Keep / Rival Squad
  Offset(0.885, 0.38), // Stage 4: Storm Sanctum Boss
];

const Offset _baseGateCenter = Offset(0.720, 0.45);
const List<String> _requiredKeyOrder = ['ember_key', 'tide_key', 'dawn_key'];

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

  Widget _header(bool compact) {
    final run = widget.runState;
    return Container(
      height: compact ? 52 : 62,
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14),
      decoration: const BoxDecoration(
        color: Color(0xCC14223D),
        border: Border(
          bottom: BorderSide(color: AppPalette.glassRim, width: 1.4),
        ),
      ),
      child: Row(
        children: [
          GlossyIconButton(
            icon: const Icon(Icons.home_rounded, color: Colors.white),
            onPressed: widget.onHome,
            tooltip: 'Home',
          ),
          SizedBox(width: compact ? 8 : 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: OutlinedText(
                text: 'ADVENTURE LADDER',
                fontSize: compact ? 18 : 24,
                strokeWidth: 3.0,
                fillColor: AppPalette.goldBright,
                maxLines: 1,
              ),
            ),
          ),
          const Spacer(),
          _statPill(
            leading: ElementBadge.icon(GameIconId.coin, size: 17),
            label: '${run.p1Gold}G',
            borderColor: AppPalette.gold,
          ),
          SizedBox(width: compact ? 6 : 8),
          _keyCounterPill(run),
          SizedBox(width: compact ? 6 : 8),
          GlossyIconButton(
            icon: const Icon(
              Icons.help_outline_rounded,
              color: Colors.white,
              size: 21,
            ),
            onPressed: () => AuctionGuideDialog.show(
              context,
              activeMode: AuctionGuideMode.ladderGate,
            ),
            tooltip: 'Sanctum Gate guide',
          ),
          const SizedBox(width: 4),
          GlossyIconButton(
            icon: const Icon(
              Icons.settings_rounded,
              color: Colors.white,
              size: 21,
            ),
            onPressed: () => unawaited(_settings()),
            tooltip: 'Settings',
          ),
          if (kDebugMode) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                widget.audioService.playUiClick();
                unawaited(_dev());
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.panelDeep,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppPalette.gold, width: 1.5),
                ),
                child: Text(
                  'DEV',
                  style: gameTextStyles.display.copyWith(
                    color: AppPalette.goldBright,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statPill({
    required Widget leading,
    required String label,
    required Color borderColor,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppPalette.ink.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderColor, width: 1.8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leading,
        const SizedBox(width: 5),
        Text(
          label,
          style: gameTextStyles.display.copyWith(
            color: AppPalette.goldBright,
            fontSize: 13.5,
          ),
        ),
      ],
    ),
  );

  Widget _keyCounterPill(RunState run) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppPalette.ink.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: run.hasAllKeys ? AppPalette.ctaGreenTop : AppPalette.glassRim,
        width: 1.8,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final id in _requiredKeyOrder)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: ElementBadge.icon(
              GameIconId.key,
              size: 16,
              monochromeColor: run.ownedKeyIds.contains(id)
                  ? AppPalette.goldBright
                  : const Color(0xFF475775),
            ),
          ),
        const SizedBox(width: 4),
        Text(
          '${run.ownedKeyIds.length}/3',
          style: gameTextStyles.display.copyWith(
            color: run.hasAllKeys
                ? AppPalette.ctaGreenTop
                : AppPalette.textPrimary,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );

  Widget _map(bool compact) {
    final run = widget.runState;
    final hasBounty = run.missedKeyIds.isNotEmpty;
    final yShift = hasBounty ? -0.075 : 0.0;
    final centers = [
      for (final p in _baseIslandCenters)
        Offset(p.dx, (p.dy + yShift).clamp(0.24, 0.72)),
    ];
    final gatePos = Offset(
      _baseGateCenter.dx,
      (_baseGateCenter.dy + yShift).clamp(0.24, 0.72),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final stageW = (w * 0.142).clamp(92.0, 128.0);
        final stageH = compact ? 74.0 : 90.0;
        final bossW = (w * 0.162).clamp(104.0, 148.0);
        final bossH = compact ? 86.0 : 106.0;
        final gateW = (w * 0.088).clamp(62.0, 86.0);
        final gateH = compact ? 76.0 : 92.0;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _MapPainter(
                    cleared: run.clearedStages,
                    hasAllKeys: run.hasAllKeys,
                    centers: centers,
                    gateCenter: gatePos,
                  ),
                ),
              ),
            ),
            for (var i = 0; i < 4; i++)
              _positionedNode(
                index: i,
                cx: w * centers[i].dx,
                cy: h * centers[i].dy,
                nodeW: i == 3 ? bossW : stageW,
                nodeH: i == 3 ? bossH : stageH,
                compact: compact,
              ),
            Positioned(
              left: w * gatePos.dx - gateW / 2,
              top: h * gatePos.dy - gateH / 2 - 4,
              width: gateW,
              height: gateH,
              child: _gate(compact),
            ),
            if (hasBounty)
              Positioned(
                left: 10,
                right: 10,
                bottom: compact ? 4 : 8,
                child: _bountyBar(compact, run),
              ),
          ],
        );
      },
    );
  }

  Widget _positionedNode({
    required int index,
    required double cx,
    required double cy,
    required double nodeW,
    required double nodeH,
    required bool compact,
  }) => Positioned(
    left: cx - nodeW / 2,
    top: cy - nodeH / 2 - (compact ? 18 : 22),
    width: nodeW,
    height: nodeH + (compact ? 18 : 22),
    child: AnimatedBuilder(
      animation: _ambient,
      builder: (context, child) {
        final wave = math.sin(_ambient.value * math.pi * 2 + index * 1.4);
        final dy = wave * (index == _selected ? 4.2 : 2.6);
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (_selected == index)
            const Icon(
              Icons.arrow_drop_down_rounded,
              color: AppPalette.goldBright,
              size: 24,
              shadows: [Shadow(color: AppPalette.ink, blurRadius: 4)],
            )
          else
            SizedBox(height: compact ? 16 : 20),
          SizedBox(
            width: nodeW,
            height: nodeH,
            child: _node(index, compact),
          ),
        ],
      ),
    ),
  );

  Widget _node(int index, bool compact) {
    final stage = widget.gameData.getStage(index);
    final run = widget.runState;
    final cleared = run.clearedStages.contains(index);
    final isBoss = index == 3;
    final unlocked =
        (index == 0 || run.clearedStages.contains(index - 1)) &&
        (!isBoss || run.hasAllKeys);
    final selected = _selected == index;
    final hasRival = index == 2 && run.rivalDraftedIds.isNotEmpty;

    final borderColor = selected
        ? AppPalette.goldBright
        : cleared
        ? AppPalette.gold
        : unlocked
        ? (isBoss ? AppPalette.elSpecial : AppPalette.ctaBlueTop)
        : const Color(0xFF56688A);

    final topColor = !unlocked
        ? AppPalette.lockedTop
        : cleared
        ? const Color(0xFF2B6F4F)
        : isBoss
        ? const Color(0xFF6B2A7A)
        : const Color(0xFF2B4D8A);

    final botColor = !unlocked
        ? AppPalette.lockedBot
        : cleared
        ? const Color(0xFF1A4331)
        : isBoss
        ? const Color(0xFF351345)
        : AppPalette.panelDeep;

    return GestureDetector(
      onTap: () {
        if (unlocked) {
          widget.audioService.playUiClick();
        } else {
          widget.audioService.playUiLocked();
        }
        setState(() => _selected = index);
      },
      child: AnimatedScale(
        scale: selected ? 1.07 : 1.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 5 : 7,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, botColor],
            ),
            borderRadius: BorderRadius.circular(isBoss ? 22 : 18),
            border: Border.all(
              color: borderColor,
              width: selected ? 3.2 : 2.4,
            ),
            boxShadow: [
              const BoxShadow(
                color: Color(0xAA09101F),
                offset: Offset(0, 4),
                blurRadius: 0,
              ),
              if (selected || cleared || (isBoss && unlocked))
                BoxShadow(
                  color:
                      (isBoss && !cleared
                              ? AppPalette.elSpecial
                              : AppPalette.gold)
                          .withValues(alpha: selected ? 0.65 : 0.35),
                  blurRadius: selected ? 18 : 11,
                  spreadRadius: selected ? 1.5 : 0,
                ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    !unlocked
                        ? Icons.lock_rounded
                        : cleared
                        ? Icons.star_rounded
                        : isBoss
                        ? Icons.whatshot_rounded
                        : Icons.shield_rounded,
                    color: cleared
                        ? AppPalette.goldBright
                        : !unlocked
                        ? AppPalette.textMuted
                        : isBoss
                        ? const Color(0xFFFFA8E2)
                        : AppPalette.textPrimary,
                    size: isBoss ? (compact ? 22 : 26) : (compact ? 18 : 22),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    isBoss ? 'BOSS' : 'S${index + 1}',
                    style: gameTextStyles.display.copyWith(
                      color: cleared
                          ? AppPalette.goldBright
                          : AppPalette.textPrimary,
                      fontSize: compact ? 12 : 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                stage.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: gameTextStyles.body.copyWith(
                  color: unlocked
                      ? AppPalette.textPrimary
                      : AppPalette.textMuted,
                  fontSize: compact ? 9.5 : 10.5,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                ),
              ),
              if (hasRival) ...[
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.ctaRedBot,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'RIVAL',
                    style: gameTextStyles.body.copyWith(
                      color: AppPalette.textPrimary,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ),
              ] else if (cleared) ...[
                const SizedBox(height: 2),
                Text(
                  'CLEARED',
                  style: gameTextStyles.body.copyWith(
                    color: AppPalette.ctaGreenTop,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _gate(bool compact) {
    final run = widget.runState;
    return GestureDetector(
      onTap: () {
        widget.audioService.playUiClick();
        AuctionGuideDialog.show(
          context,
          activeMode: AuctionGuideMode.ladderGate,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: run.hasAllKeys
                ? const [Color(0xFF3E3570), Color(0xFF1A1E3D)]
                : const [Color(0xFF28243E), Color(0xFF131528)],
          ),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(36),
            bottom: Radius.circular(10),
          ),
          border: Border.all(
            color: run.hasAllKeys
                ? AppPalette.goldBright
                : AppPalette.elSpecial,
            width: 2.6,
          ),
          boxShadow: [
            const BoxShadow(color: Color(0xAA09101F), offset: Offset(0, 4)),
            BoxShadow(
              color: (run.hasAllKeys ? AppPalette.gold : AppPalette.elSpecial)
                  .withValues(alpha: run.hasAllKeys ? 0.58 : 0.30),
              blurRadius: run.hasAllKeys ? 16 : 9,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              run.hasAllKeys
                  ? Icons.lock_open_rounded
                  : Icons.lock_outline_rounded,
              size: compact ? 16 : 20,
              color: run.hasAllKeys
                  ? AppPalette.goldBright
                  : AppPalette.elSpecial,
            ),
            const SizedBox(height: 2),
            Text(
              'SANCTUM',
              style: gameTextStyles.display.copyWith(
                color: AppPalette.textPrimary,
                fontSize: compact ? 8.5 : 9.5,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final id in _requiredKeyOrder)
                  ElementBadge.icon(
                    GameIconId.key,
                    size: compact ? 14 : 16,
                    monochromeColor: run.ownedKeyIds.contains(id)
                        ? AppPalette.goldBright
                        : const Color(0xFF4F5670),
                  ),
              ],
            ),
            if (run.hasAllKeys) ...[
              const SizedBox(height: 2),
              Text(
                'OPEN',
                style: gameTextStyles.body.copyWith(
                  color: AppPalette.ctaGreenTop,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bountyBar(bool compact, RunState run) => Center(
    child: Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: AppPalette.panelBase.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.gold, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x9909101F), blurRadius: 10),
        ],
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElementBadge.icon(GameIconId.gavel, size: 16),
              const SizedBox(width: 5),
              Text(
                'BOUNTY +200G:',
                style: gameTextStyles.display.copyWith(
                  color: AppPalette.goldBright,
                  fontSize: compact ? 11.5 : 13,
                ),
              ),
            ],
          ),
          for (final id in run.missedKeyIds)
            GestureDetector(
              onTap: () {
                widget.audioService.playUiClick();
                widget.onStartBountySkirmish(id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppPalette.ctaRedTop, AppPalette.ctaRedBot],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppPalette.ink, width: 1.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElementBadge.icon(
                      GameIconId.key,
                      size: 13,
                      monochromeColor: AppPalette.goldBright,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.gameData.getItem(id).name,
                      style: gameTextStyles.body.copyWith(
                        color: AppPalette.textPrimary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _dock(bool compact, StageDef stage) {
    final run = widget.runState;
    final missing = RunState.requiredKeyIds.difference(run.ownedKeyIds);
    final cleared = run.clearedStages.contains(_selected);
    final unlocked =
        (_selected == 0 || run.clearedStages.contains(_selected - 1)) &&
        (!stage.isBossStage || run.hasAllKeys);

    return Container(
      margin: EdgeInsets.fromLTRB(
        compact ? 8 : 12,
        4,
        compact ? 8 : 12,
        compact ? 6 : 10,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: AppPalette.panelBase.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.gold, width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0xAA060A14),
            blurRadius: 14,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(flex: 4, child: _squadSummary(compact, run)),
          Container(
            width: 1.5,
            height: compact ? 64 : 78,
            margin: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
            color: const Color(0x554F74B3),
          ),
          Expanded(
            flex: 3,
            child: _stageSummary(compact, stage, unlocked, cleared),
          ),
          SizedBox(width: compact ? 8 : 12),
          SizedBox(
            width: compact ? 142 : 178,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlossyButton.gold(
                  label: stage.isBossStage
                      ? 'ENTER BOSS'
                      : cleared
                      ? 'REPLAY STAGE'
                      : 'FIGHT STAGE',
                  minHeight: compact ? 42 : 48,
                  enabled: unlocked,
                  onPressed: () => widget.onFightStage(_selected),
                ),
                if (stage.isBossStage && missing.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Need: '
                    '${missing.map(
                      (id) => widget.gameData.getItem(id).name,
                    ).join(', ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: gameTextStyles.body.copyWith(
                      color: AppPalette.ctaRedTop,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ] else if (!unlocked) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Clear Stage $_selected first',
                    maxLines: 1,
                    style: gameTextStyles.body.copyWith(
                      color: AppPalette.textMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _squadSummary(bool compact, RunState run) {
    final team = run.p1TeamIds;
    if (team.isEmpty) {
      return Text(
        'No monsters drafted yet.',
        style: gameTextStyles.body.copyWith(color: AppPalette.textMuted),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final id in team) ...[
              Expanded(child: _miniUnitCard(id, compact, run)),
              if (id != team.last) const SizedBox(width: 6),
            ],
          ],
        ),
        if (run.activeRunes.isNotEmpty) ...[
          const SizedBox(height: 5),
          SizedBox(
            height: 20,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final rune in run.activeRunes)
                  Container(
                    margin: const EdgeInsets.only(right: 5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.panelDeep,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppPalette.stamina.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          rune.iconPath,
                          width: 12,
                          height: 12,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.auto_awesome_rounded,
                            size: 11,
                            color: AppPalette.stamina,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rune.name,
                          style: gameTextStyles.body.copyWith(
                            color: AppPalette.textPrimary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _miniUnitCard(String id, bool compact, RunState run) {
    final monster = widget.gameData.monstersById[id];
    if (monster == null) {
      return const SizedBox.shrink();
    }
    final hp = (run.monsterCurrentHp[id] ?? monster.hp).clamp(0, monster.hp);
    final ratio = monster.hp > 0 ? hp / monster.hp : 0.0;
    final ko = hp <= 0;
    final barColor = ratio > 0.5
        ? AppPalette.hpHigh
        : ratio > 0.25
        ? AppPalette.hpMid
        : AppPalette.hpLow;
    return Container(
      padding: EdgeInsets.all(compact ? 4 : 6),
      decoration: BoxDecoration(
        color: AppPalette.panelDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: ko ? AppPalette.ctaRedTop : AppPalette.glassRim,
          width: 1.4,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              SizedBox(
                width: compact ? 22 : 28,
                height: compact ? 22 : 28,
                child: ColorFiltered(
                  colorFilter: ko
                      ? const ColorFilter.mode(
                          Color(0x99303848),
                          BlendMode.srcATop,
                        )
                      : const ColorFilter.mode(
                          Colors.transparent,
                          BlendMode.dst,
                        ),
                  child: Image.asset(
                    monster.spritePath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => ElementBadge.element(
                      monster.element,
                      size: compact ? 18 : 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  monster.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: gameTextStyles.display.copyWith(
                    color: ko ? AppPalette.textMuted : AppPalette.textPrimary,
                    fontSize: compact ? 10 : 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            height: 7,
            decoration: BoxDecoration(
              color: AppPalette.ink,
              borderRadius: BorderRadius.circular(5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ratio,
                child: ColoredBox(color: barColor),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            ko ? 'KO' : '$hp/${monster.hp}',
            style: gameTextStyles.body.copyWith(
              color: ko ? AppPalette.ctaRedTop : AppPalette.textSecondary,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stageSummary(
    bool compact,
    StageDef stage,
    bool unlocked,
    bool cleared,
  ) {
    final biome = stage.backgroundId.replaceAll('_', ' ').toUpperCase();
    final statusColor = cleared
        ? AppPalette.ctaGreenTop
        : unlocked
        ? AppPalette.goldBright
        : AppPalette.textMuted;
    final statusText = cleared
        ? 'CLEARED'
        : unlocked
        ? 'READY'
        : 'LOCKED';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedText(
          text: stage.name.toUpperCase(),
          fontSize: compact ? 15 : 18,
          strokeWidth: 2.4,
          fillColor: AppPalette.goldBright,
          maxLines: 1,
        ),
        const SizedBox(height: 2),
        Text(
          biome,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: gameTextStyles.caption.copyWith(
            color: AppPalette.textSecondary,
            fontSize: 9.5,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 3,
          alignment: WrapAlignment.center,
          children: [
            _dockTag(statusText, statusColor),
            _dockTag(
              stage.isBossStage
                  ? 'FINAL BOSS'
                  : '${stage.goldReward}G +${stage.bonusGold}G',
              stage.isBossStage ? AppPalette.elSpecial : AppPalette.goldBright,
            ),
          ],
        ),
      ],
    );
  }

  Widget _dockTag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppPalette.panelDeep,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.75)),
    ),
    child: Text(
      text,
      style: gameTextStyles.body.copyWith(
        color: color,
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        height: 1.0,
      ),
    ),
  );

  Future<void> _settings() {
    var musicVol = widget.settingsStore.musicVol;
    var sfxVol = widget.settingsStore.sfxVol;
    return showDialog<void>(
      context: context,
      barrierColor: const Color(0xA6060A14),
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
                  color: Color(0xCC060A14),
                  blurRadius: 20,
                  offset: Offset(0, 10),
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

class _MapSky extends StatelessWidget {
  const _MapSky({required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) => CustomPaint(
      painter: _SkyPainter(phase: animation.value),
      child: const SizedBox.expand(),
    ),
  );
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.phase});
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1F6FB2),
            Color(0xFF4EB7FF),
            Color(0xFF8CD6E8),
            Color(0xFF284375),
          ],
          stops: [0.0, 0.36, 0.68, 1.0],
        ).createShader(rect),
    );

    // Distant sunlit glow behind upper horizon
    final sunPos = Offset(size.width * 0.24, size.height * 0.22);
    canvas.drawCircle(
      sunPos,
      size.shortestSide * 0.34,
      Paint()
        ..shader =
            const RadialGradient(
              colors: [
                Color(0x66FFE47A),
                Color(0x00FFE47A),
              ],
            ).createShader(
              Rect.fromCircle(center: sunPos, radius: size.shortestSide * 0.34),
            ),
    );

    // Soft drifting cloud bands
    final cloudPaint = Paint()..color = const Color(0x40FFFFFF);
    final drift = math.sin(phase * math.pi * 2) * 18.0;
    for (var i = 0; i < 6; i++) {
      final cx =
          size.width * ((i * 0.19 + 0.08) % 1.0) +
          (i.isEven ? drift : -drift * 0.7);
      final cy = size.height * (0.20 + (i % 3) * 0.19);
      final rw = 64.0 + (i % 3) * 26.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: rw * 2, height: 24),
          const Radius.circular(18),
        ),
        cloudPaint,
      );
      canvas.drawCircle(Offset(cx - rw * 0.28, cy - 8), 20, cloudPaint);
      canvas.drawCircle(Offset(cx + rw * 0.18, cy - 10), 24, cloudPaint);
    }

    // Subtle twilight mist along the lower edge behind the dock
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x0009101F), Color(0xAA0E1729)],
          stops: [0.64, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) => oldDelegate.phase != phase;
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.cleared,
    required this.hasAllKeys,
    required this.centers,
    required this.gateCenter,
  });

  final Set<int> cleared;
  final bool hasAllKeys;
  final List<Offset> centers;
  final Offset gateCenter;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = [
      for (final c in centers) Offset(size.width * c.dx, size.height * c.dy),
    ];
    final gate = Offset(
      size.width * gateCenter.dx,
      size.height * gateCenter.dy,
    );

    // Adventure trail: S1 -> S2 -> S3 -> Gate -> S4
    _drawTrail(canvas, pts[0], pts[1], -34, cleared.contains(0));
    _drawTrail(canvas, pts[1], pts[2], -30, cleared.contains(1));
    _drawTrail(canvas, pts[2], gate, -26, cleared.contains(2));
    _drawTrail(canvas, gate, pts[3], -22, hasAllKeys);

    // 4 floating biome islands seated beneath each node
    _drawIsland(
      canvas,
      pts[0] + const Offset(0, 26),
      rx: 66,
      ry: 16,
      depth: 42,
      topColor: const Color(0xFF4CD15D),
      rimColor: const Color(0xFF288E3C),
      rockColor: const Color(0xFF8C6239),
      rockDark: const Color(0xFF5A3D22),
    );
    _drawIsland(
      canvas,
      pts[1] + const Offset(0, 26),
      rx: 68,
      ry: 16,
      depth: 46,
      topColor: const Color(0xFF4FD8C6),
      rimColor: const Color(0xFF1E8D9E),
      rockColor: const Color(0xFF4D6B82),
      rockDark: const Color(0xFF2B4154),
      waterfall: true,
    );
    _drawIsland(
      canvas,
      pts[2] + const Offset(0, 26),
      rx: 68,
      ry: 16,
      depth: 48,
      topColor: const Color(0xFFE07D3F),
      rimColor: const Color(0xFFA04318),
      rockColor: const Color(0xFF4A3D4F),
      rockDark: const Color(0xFF2A2130),
    );
    _drawIsland(
      canvas,
      pts[3] + const Offset(0, 32),
      rx: 80,
      ry: 18,
      depth: 58,
      topColor: const Color(0xFF9C4BE8),
      rimColor: const Color(0xFF5C2199),
      rockColor: const Color(0xFF2E2242),
      rockDark: const Color(0xFF171026),
      bossGlow: hasAllKeys,
    );
  }

  void _drawTrail(
    Canvas canvas,
    Offset start,
    Offset end,
    double archLift,
    bool lit,
  ) {
    final mid = Offset(
      (start.dx + end.dx) / 2,
      (start.dy + end.dy) / 2 + archLift,
    );
    final path = Path()
      ..moveTo(start.dx, start.dy + 12)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy + 12);
    final metrics = path.computeMetrics();
    final outline = Paint()..color = AppPalette.ink.withValues(alpha: 0.72);
    final dot = Paint()
      ..color = lit ? AppPalette.goldBright : const Color(0xFFB5C7E6);
    for (final metric in metrics) {
      for (var d = 0.0; d < metric.length; d += 18) {
        final t = metric.getTangentForOffset(d);
        if (t != null) {
          canvas.drawCircle(t.position, 5.2, outline);
          canvas.drawCircle(t.position, 3.2, dot);
        }
      }
    }
  }

  void _drawIsland(
    Canvas canvas,
    Offset c, {
    required double rx,
    required double ry,
    required double depth,
    required Color topColor,
    required Color rimColor,
    required Color rockColor,
    required Color rockDark,
    bool waterfall = false,
    bool bossGlow = false,
  }) {
    if (bossGlow) {
      canvas.drawCircle(
        c,
        rx * 1.15,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppPalette.elSpecial.withValues(alpha: 0.42),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: rx * 1.15)),
      );
    }

    // Faceted underside rock cone
    final rockPath = Path()
      ..moveTo(c.dx - rx * 0.92, c.dy + 2)
      ..lineTo(c.dx - rx * 0.58, c.dy + depth * 0.72)
      ..lineTo(c.dx - rx * 0.16, c.dy + depth)
      ..lineTo(c.dx + rx * 0.12, c.dy + depth * 0.80)
      ..lineTo(c.dx + rx * 0.42, c.dy + depth * 0.94)
      ..lineTo(c.dx + rx * 0.76, c.dy + depth * 0.55)
      ..lineTo(c.dx + rx * 0.92, c.dy + 2)
      ..close();

    final shadeRight = Path()
      ..moveTo(c.dx + rx * 0.02, c.dy + 2)
      ..lineTo(c.dx - rx * 0.16, c.dy + depth)
      ..lineTo(c.dx + rx * 0.12, c.dy + depth * 0.80)
      ..lineTo(c.dx + rx * 0.42, c.dy + depth * 0.94)
      ..lineTo(c.dx + rx * 0.76, c.dy + depth * 0.55)
      ..lineTo(c.dx + rx * 0.92, c.dy + 2)
      ..close();

    final inkStroke = Paint()
      ..color = AppPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(rockPath, Paint()..color = rockColor);
    canvas.drawPath(shadeRight, Paint()..color = rockDark);
    canvas.drawPath(rockPath, inkStroke);

    if (waterfall) {
      final stream = RRect.fromRectAndRadius(
        Rect.fromLTWH(c.dx - 7, c.dy + 4, 14, depth * 0.92),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        stream,
        Paint()..color = const Color(0xBB4EB7FF),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(c.dx - 2, c.dy + 4, 4, depth * 0.85),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xCCFFFFFF),
      );
    }

    // Thick rim slab + sunlit turf top
    final rimRect = Rect.fromCenter(
      center: c + const Offset(0, 5),
      width: rx * 2,
      height: ry * 2.1,
    );
    canvas.drawOval(rimRect, Paint()..color = rimColor);
    canvas.drawOval(rimRect, inkStroke);

    final topRect = Rect.fromCenter(
      center: c,
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(topRect, Paint()..color = topColor);
    canvas.drawOval(topRect, inkStroke);

    // Inner specular lip
    canvas.drawOval(
      Rect.fromCenter(
        center: c - const Offset(0, 2.5),
        width: rx * 1.48,
        height: ry * 0.9,
      ),
      Paint()..color = const Color(0x40FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.cleared != cleared ||
      oldDelegate.hasAllKeys != hasAllKeys ||
      oldDelegate.centers != centers;
}
