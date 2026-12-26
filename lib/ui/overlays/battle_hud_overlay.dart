import 'dart:async';

import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:bid_to_brawl/ui/widgets/skill_card.dart';
import 'package:material_ui/material_ui.dart';

class BattleHudOverlay extends StatelessWidget {
  const BattleHudOverlay({
    super.key,
    required this.engine,
    required this.gameData,
    required this.audioService,
    required this.stageLabel,
    required this.isLocalPvp,
    required this.auto,
    required this.animSpeed,
    required this.isAnimating,
    required this.targetingIndex,
    required this.activeSkillBanner,
    required this.onSpeed,
    required this.onAuto,
    required this.onPause,
    required this.onExit,
    required this.onSkill,
    required this.onCharge,
  });

  final BattleEngine engine;
  final GameData gameData;
  final AudioService audioService;
  final String stageLabel;
  final bool isLocalPvp;
  final bool auto;
  final bool isAnimating;
  final double animSpeed;
  final int? targetingIndex;
  final String? activeSkillBanner;
  final ValueChanged<double> onSpeed;
  final ValueChanged<bool> onAuto;
  final VoidCallback onPause;
  final VoidCallback onExit;
  final VoidCallback onCharge;
  final ValueChanged<int> onSkill;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final unit = engine.currentUnit;
        final moves = unit == null
            ? const <MoveDef>[]
            : gameData.getMovesForMonster(unit.monsterDef);
        final canAct =
            !isAnimating &&
            unit != null &&
            (isLocalPvp || unit.team == 0) &&
            (!auto || (isLocalPvp && unit.team == 1));
        final banner = activeSkillBanner;
        return Column(
          children: [
            _topBar(unit),
            const Spacer(),
            if (banner != null) _skillBanner(banner),
            if (targetingIndex != null) _targetingBanner(),
            _skillDock(
              unit,
              moves,
              unit == null
                  ? null
                  : gameData.getSpecialMoveForMonster(unit.monsterDef),
              canAct,
              constraints,
            ),
          ],
        );
      },
    ),
  );

  Widget _topBar(BattleUnit? unit) {
    final isNormalSpeed = (animSpeed - 1.0).abs() < 0.01;
    final turnOrder = engine.previewNextTurns();
    return Container(
      height: 56,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB3061620), Color(0x00061620)],
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          isNormalSpeed
              ? GlossyButton(
                  label: '1x',
                  minHeight: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onPressed: () => onSpeed(2),
                )
              : GlossyButton.gold(
                  label: '2x',
                  minHeight: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onPressed: () => onSpeed(1),
                ),
          const SizedBox(width: 6),
          if (isLocalPvp)
            _turnIndicator(unit)
          else if (auto)
            GlossyButton.gold(
              label: 'AUTO',
              minHeight: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              onPressed: () => onAuto(false),
            )
          else
            GlossyButton.steel(
              label: 'MANUAL',
              minHeight: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              onPressed: () => onAuto(true),
            ),
          const SizedBox(width: 6),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.ink.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppPalette.gold, width: 2.0),
                  boxShadow: const [
                    BoxShadow(
                      color: AppPalette.ink,
                      offset: Offset(0, 2.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (index, actor) in turnOrder.indexed)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _portrait(actor, active: index == 0),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _pill(
            stageLabel,
            AppPalette.headerTealBot.withValues(alpha: 0.92),
            maxWidth: 140,
          ),
          const SizedBox(width: 6),
          GlossyIconButton(
            icon: const Icon(
              Icons.settings_rounded,
              color: AppPalette.textPrimary,
            ),
            tooltip: 'Settings',
            ringColor: AppPalette.glassRim,
            onPressed: onPause,
            size: 38,
          ),
          const SizedBox(width: 4),
          GlossyIconButton.close(
            tooltip: 'Forfeit',
            onPressed: onExit,
            size: 38,
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _turnIndicator(BattleUnit? unit) {
    final isPlayerOne = unit?.team != 1;
    final playerLabel = isPlayerOne ? 'PLAYER 1' : 'PLAYER 2';
    return Semantics(
      label: '$playerLabel turn',
      liveRegion: true,
      child: Container(
        width: 112,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isPlayerOne
                ? const [Color(0xFF398DDC), Color(0xFF174B91)]
                : const [Color(0xFFE45B55), Color(0xFF8E292F)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppPalette.goldBright, width: 2.2),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.ink,
              offset: Offset(0, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              playerLabel,
              maxLines: 1,
              style: gameTextStyles.display.copyWith(
                color: AppPalette.textPrimary,
                fontSize: 11.5,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'YOUR TURN',
              maxLines: 1,
              style: gameTextStyles.caption.copyWith(
                color: AppPalette.goldBright,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skillBanner(String banner) => Container(
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 5),
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppPalette.headerTealTop, AppPalette.headerTealBot],
      ),
      border: Border.all(color: AppPalette.gold, width: 2.4),
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(
          color: AppPalette.ink,
          offset: Offset(0, 3),
          blurRadius: 0,
        ),
      ],
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: OutlinedText(
        text: banner,
        fontSize: 18,
        strokeWidth: 2.8,
        fillColor: AppPalette.goldBright,
        maxLines: 1,
      ),
    ),
  );

  Widget _targetingBanner() => Container(
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 5),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppPalette.ctaGoldTop, AppPalette.ctaGoldBot],
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppPalette.ink, width: 2.0),
      boxShadow: const [
        BoxShadow(
          color: AppPalette.ctaGoldLip,
          offset: Offset(0, 2),
          blurRadius: 0,
        ),
      ],
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'TAP A TARGET \u2022 TAP SKILL AGAIN TO CANCEL',
        style: gameTextStyles.caption.copyWith(
          color: AppPalette.textOnGold,
          fontWeight: FontWeight.w900,
          fontSize: 11,
          letterSpacing: 0.7,
        ),
      ),
    ),
  );

  Widget _skillDock(
    BattleUnit? unit,
    List<MoveDef> moves,
    MoveDef? specialMove,
    bool canAct,
    BoxConstraints constraints,
  ) => Container(
    padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppPalette.dockTrayTop, AppPalette.dockTrayBot],
      ),
      border: const Border(
        top: BorderSide(color: AppPalette.ink, width: 3.0),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55FFFFFF),
          offset: Offset(0, 1.5),
          blurRadius: 0,
        ),
      ],
    ),
    child: SizedBox(
      height: (constraints.maxHeight * 0.085).clamp(54.0, 62.0),
      child: Row(
        children: [
          if (unit != null && constraints.maxWidth >= 1060) _unitSummary(unit),
          for (var index = 0; index < 4; index++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: index < moves.length
                    ? SkillCard(
                        move: moves[index],
                        currentStamina: unit?.stamina ?? 0,
                        cooldownRemaining: unit == null
                            ? 0
                            : unit.cooldowns[moves[index].id] ?? 0,
                        isSelected: targetingIndex == index,
                        isDisabled: !canAct,
                        onTap: () {
                          unawaited(audioService.playSfx(SfxId.uiClick));
                          onSkill(index);
                        },
                        onDisabledTap: () => unawaited(
                          audioService.playSfx(SfxId.uiLocked),
                        ),
                        minHeight: 54,
                      )
                    : const SizedBox(height: 54),
              ),
            ),
          if (specialMove != null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: SkillCard(
                  move: specialMove,
                  currentStamina: unit?.stamina ?? 0,
                  cooldownRemaining: 0,
                  isSpecial: true,
                  lockedLabel: unit == null || unit.specialReady
                      ? null
                      : 'CHARGE ${unit.charge}%',
                  isDisabled: !canAct || unit?.specialReady != true,
                  onTap: () {
                    unawaited(audioService.playSfx(SfxId.uiClick));
                    onSkill(BattleEngine.specialSkillIndex);
                  },
                  onDisabledTap: () => unawaited(
                    audioService.playSfx(SfxId.uiLocked),
                  ),
                  minHeight: 54,
                ),
              ),
            ),
          const SizedBox(width: 5),
          SizedBox(
            width: 66,
            child: GlossyButton.charge(
              label: 'REST\n+${BattleEngine.restStamina}',
              minHeight: 54,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              enabled: canAct,
              onPressed: onCharge,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _unitSummary(BattleUnit unit) => Container(
    width: 138,
    margin: const EdgeInsets.only(right: 6),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppPalette.headerTealTop, AppPalette.headerTealBot],
      ),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppPalette.ink, width: 2.2),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 126,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              unit.monsterDef.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: gameTextStyles.display.copyWith(
                color: AppPalette.textPrimary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            ElementBadge.element(
              unit.monsterDef.element,
              size: 22,
              framed: true,
            ),
            const SizedBox(height: 2),
            Text(
              '${unit.hp}/${unit.maxHp} HP \u2022 ${unit.stamina} STAM',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: gameTextStyles.stat.copyWith(
                color: AppPalette.goldBright,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _portrait(BattleUnit unit, {required bool active}) {
    final name = unit.monsterDef.name;
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
    return Tooltip(
      message: name,
      child: Container(
        width: active ? 42 : 34,
        height: active ? 42 : 34,
        decoration: BoxDecoration(
          color: Color(unit.monsterDef.element.colorHex),
          border: Border.all(
            color: active ? AppPalette.goldBright : AppPalette.ink,
            width: active ? 2.6 : 1.8,
          ),
          borderRadius: BorderRadius.circular(7),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppPalette.goldBright.withValues(alpha: 0.55),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                initial,
                style: gameTextStyles.display.copyWith(
                  color: AppPalette.textPrimary,
                  fontSize: active ? 18 : 15,
                ),
              ),
              Positioned.fill(
                child: Image.asset(
                  unit.monsterDef.spritePath,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stack) =>
                      const SizedBox.shrink(),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 4,
                  color: unit.team == 0
                      ? AppPalette.ctaBlueTop
                      : AppPalette.ctaRedTop,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, Color color, {double? maxWidth}) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.gold, width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.ink,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Text(
        text,
        style: gameTextStyles.caption.copyWith(
          color: AppPalette.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 10.5,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    if (maxWidth == null) {
      return badge;
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: badge,
    );
  }
}
