import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/constants.dart';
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
        return Column(
          children: [
            _topBar(unit),
            const Spacer(),
            if (activeSkillBanner != null) _skillBanner(),
            if (targetingIndex != null) _targetingBanner(),
            _skillDock(unit, moves, constraints),
          ],
        );
      },
    ),
  );

  Widget _topBar(BattleUnit? unit) => SizedBox(
    height: 64,
    child: Row(
      children: [
        const SizedBox(width: 8),
        GlossyButton(
          label: animSpeed == 1 ? '1x' : '2x',
          minHeight: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          onPressed: () => onSpeed(animSpeed == 1 ? 2 : 1),
        ),
        const SizedBox(width: 6),
        if (isLocalPvp)
          _pill(
            unit?.team == 0 ? 'P1' : 'P2',
            unit?.team == 0
                ? const Color(colorPrimaryBlue)
                : const Color(colorDanger),
          )
        else
          GlossyButton.gold(
            label: auto ? 'AUTO' : 'MANUAL',
            minHeight: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onPressed: () => onAuto(!auto),
          ),
        Expanded(
          child: Center(
            child: Wrap(
              spacing: 3,
              children: [
                for (final (index, actor) in engine.previewNextTurns().indexed)
                  _portrait(actor, index == 0),
              ],
            ),
          ),
        ),
        _pill(stageLabel, const Color(colorInk)),
        const SizedBox(width: 4),
        GlossyIconButton(
          icon: const Icon(Icons.settings, color: Colors.white),
          tooltip: 'Settings',
          onPressed: onPause,
          size: 40,
        ),
        GlossyIconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          tooltip: 'Forfeit',
          gradientColors: const [Color(colorDanger), Color(colorDangerDeep)],
          onPressed: onExit,
          size: 40,
        ),
        const SizedBox(width: 8),
      ],
    ),
  );

  Widget _skillBanner() => Container(
    margin: const EdgeInsets.only(bottom: 4),
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(colorFrame),
      border: Border.all(color: const Color(colorGoldRim), width: 2),
      borderRadius: BorderRadius.circular(12),
    ),
    child: OutlinedText(text: activeSkillBanner!, fontSize: 18),
  );

  Widget _targetingBanner() => Container(
    margin: const EdgeInsets.only(bottom: 4),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xff5c4500),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text(
      'TAP A TARGET ? TAP SKILL AGAIN TO CANCEL',
      style: TextStyle(
        color: Color(0xffffd54f),
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
    ),
  );

  Widget _skillDock(
    BattleUnit? unit,
    List<MoveDef> moves,
    BoxConstraints constraints,
  ) => Container(
    padding: const EdgeInsets.fromLTRB(8, 5, 8, 8),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xdd0e1320), Color(0xee1b2236)],
      ),
    ),
    child: SizedBox(
      height: (constraints.maxHeight * .18).clamp(78, 120).toDouble(),
      child: Row(
        children: [
          if (unit != null && constraints.maxWidth >= 1060)
            SizedBox(
              width: 130,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    unit.monsterDef.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ElementBadge.element(unit.monsterDef.element, size: 23),
                  Text(
                    '${unit.hp}/${unit.maxHp} HP  ${unit.stamina} STAM',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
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
                        isDisabled:
                            isAnimating ||
                            unit == null ||
                            (!isLocalPvp && unit.team == 1) ||
                            (auto && unit.team == 0),
                        onTap: () => onSkill(index),
                        onDisabledTap: () =>
                            audioService.playSfx(SfxId.uiLocked),
                        minHeight: 72,
                      )
                    : const SizedBox(height: 72),
              ),
            ),
          SizedBox(
            width: 82,
            child: GlossyButton.charge(
              label: 'CHARGE\n+50',
              minHeight: 74,
              padding: const EdgeInsets.all(4),
              enabled:
                  !isAnimating &&
                  unit != null &&
                  (unit.team == 0 || isLocalPvp) &&
                  (!auto || isLocalPvp && unit.team == 1),
              onPressed: onCharge,
              onDisabledTap: () => audioService.playSfx(SfxId.uiLocked),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _portrait(BattleUnit unit, bool active) => Container(
    width: active ? 46 : 36,
    height: active ? 46 : 36,
    decoration: BoxDecoration(
      color: Color(unit.monsterDef.element.colorHex),
      border: Border.all(
        color: active
            ? const Color(colorActiveGold)
            : const Color(colorGoldRim),
        width: active ? 3 : 2,
      ),
      borderRadius: BorderRadius.circular(7),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            unit.monsterDef.name.substring(0, 1).toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          Positioned.fill(
            child: Image.asset(
              unit.monsterDef.spritePath,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => const SizedBox.shrink(),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 4,
              color: unit.team == 0
                  ? const Color(colorPrimaryBlue)
                  : const Color(colorDanger),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _pill(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(colorGoldRim)),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 10,
      ),
      maxLines: 1,
    ),
  );
}
