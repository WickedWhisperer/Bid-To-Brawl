import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/monster_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/game/bid_to_brawl_game.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/widgets.dart';

@immutable
class DisplayUnitSnapshot {
  const DisplayUnitSnapshot({
    required this.hp,
    required this.maxHp,
    required this.shield,
    required this.stamina,
    required this.maxStamina,
    required this.charge,
    required this.burnTurns,
    required this.stunTurns,
    required this.stunImmuneTurns,
    required this.permanentStunImmune,
    required this.empowerTurns,
    required this.isAlive,
    required this.element,
    required this.monsterDef,
    required this.team,
    required this.isBoss,
  });
  factory DisplayUnitSnapshot.fromUnit(BattleUnit u) => DisplayUnitSnapshot(
    hp: u.hp,
    maxHp: u.maxHp,
    shield: u.shield,
    stamina: u.stamina,
    maxStamina: u.maxStamina,
    charge: u.charge,
    burnTurns: u.burnTurns,
    stunTurns: u.stunTurns,
    stunImmuneTurns: u.stunImmuneTurns,
    permanentStunImmune: u.permanentStunImmune,
    empowerTurns: u.empowerTurns,
    isAlive: u.isAlive,
    element: u.monsterDef.element,
    monsterDef: u.monsterDef,
    team: u.team,
    isBoss: u.isBoss,
  );
  final int hp;
  final int maxHp;
  final int shield;
  final int stamina;
  final int maxStamina;
  final int charge;
  final int burnTurns;
  final int stunTurns;
  final int stunImmuneTurns;
  final int empowerTurns;
  final int team;
  final bool permanentStunImmune;
  final bool isAlive;
  final bool isBoss;
  final ElementType element;
  final MonsterDef monsterDef;
}

class UnitBarsOverlay extends StatelessWidget {
  const UnitBarsOverlay({
    super.key,
    required this.game,
    required this.engine,
    required this.snapshots,
    this.validTargetIds = const {},
    this.previewMove,
  });
  final BidToBrawlGame game;
  final BattleEngine engine;
  final Map<String, DisplayUnitSnapshot> snapshots;
  final Set<String> validTargetIds;
  final int? previewMove;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder<Map<String, UnitAnchorProjection>>(
      valueListenable: game.unitAnchorsNotifier,
      builder: (context, anchors, _) => LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final a in anchors.values)
              if (a.isAlive && snapshots[a.instanceId]?.isAlive == true)
                _unit(context, box, a, snapshots[a.instanceId]!),
          ],
        ),
      ),
    ),
  );
  Widget _unit(
    BuildContext c,
    BoxConstraints box,
    UnitAnchorProjection a,
    DisplayUnitSnapshot s,
  ) {
    final w = s.isBoss ? 128.0 : 104.0;
    final left = (a.footScreenPos.dx - w / 2).clamp(4.0, box.maxWidth - w - 4);
    final top = (a.headScreenPos.dy - 48).clamp(56.0, box.maxHeight - 58);
    final hpRatio = s.hp / s.maxHp;
    final hpColor = s.team == 0
        ? (hpRatio < .25
              ? const Color(0xffef5350)
              : hpRatio < .5
              ? const Color(0xffffb300)
              : const Color(0xff43a047))
        : const Color(0xffe53935);
    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: w,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 17,
                    decoration: BoxDecoration(
                      color: const Color(colorInk),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(colorGoldRim),
                        width: 1,
                      ),
                    ),
                    margin: const EdgeInsets.only(left: 9),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(
                              begin: 0,
                              end: hpRatio.clamp(0, 1).toDouble(),
                            ),
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) =>
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: value,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          hpColor,
                                          hpColor.withValues(alpha: .75),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                          ),
                          Center(
                            child: OutlinedText(
                              text: '${s.hp}/${s.maxHp}',
                              fontSize: 10,
                              strokeWidth: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    child: ElementBadge.element(
                      s.element,
                      size: 20,
                      framed: true,
                    ),
                  ),
                ],
              ),
              if (s.shield > 0) ...[
                const SizedBox(height: 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Container(
                    height: 4,
                    color: const Color(colorInk),
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: (s.shield / s.maxHp).clamp(0, 1).toDouble(),
                      ),
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => FractionallySizedBox(
                        widthFactor: value,
                        child: const ColoredBox(color: Color(0xff29b6f6)),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 5,
                  color: const Color(colorInk),
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: (s.stamina / s.maxStamina).clamp(0, 1).toDouble(),
                    ),
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => FractionallySizedBox(
                      widthFactor: value,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xff29b6f6), Color(0xff0277bd)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Container(
                  height: 4,
                  color: const Color(colorInk),
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: s.charge / BattleUnit.maxCharge,
                    ),
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => FractionallySizedBox(
                      widthFactor: value,
                      child: const ColoredBox(color: Color(colorActiveGold)),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (s.burnTurns > 0)
                    ElementBadge.status(
                      StatusType.burn,
                      size: 15,
                      turnsLeft: s.burnTurns,
                    ),
                  if (s.stunTurns > 0)
                    ElementBadge.status(
                      StatusType.stun,
                      size: 15,
                      turnsLeft: s.stunTurns,
                    ),
                  if (s.shield > 0)
                    ElementBadge.status(
                      StatusType.shield,
                      size: 15,
                      turnsLeft: 3,
                    ),
                  if (s.empowerTurns > 0)
                    ElementBadge.status(
                      StatusType.empower,
                      size: 15,
                      turnsLeft: s.empowerTurns,
                    ),
                  if (s.stunImmuneTurns > 0 || s.permanentStunImmune)
                    ElementBadge.stunImmune(
                      size: 15,
                      turnsLeft: s.permanentStunImmune
                          ? null
                          : s.stunImmuneTurns,
                    ),
                ],
              ),
            ],
          ),
        ),
        if (validTargetIds.contains(a.instanceId) &&
            previewMove != null &&
            previewMove! <
                (engine.currentUnit == null
                    ? 0
                    : engine.gameData
                          .getMovesForMonster(engine.currentUnit!.monsterDef)
                          .length) &&
            engine.currentUnit != null &&
            s.team != engine.currentUnit!.team &&
            engine.gameData
                    .getMovesForMonster(
                      engine.currentUnit!.monsterDef,
                    )[previewMove!]
                    .powerMult >
                0)
          _matchup(a, s, box),
      ],
    );
  }

  Widget _matchup(
    UnitAnchorProjection a,
    DisplayUnitSnapshot s,
    BoxConstraints box,
  ) {
    final actor = engine.currentUnit!;
    final move = engine.gameData.getMovesForMonster(
      actor.monsterDef,
    )[previewMove!];
    final mult = engine.gameData.getElementMultiplier(move.element, s.element);
    final weak = mult > 1;
    final resist = mult < 1;
    if (!weak && !resist) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: (a.headScreenPos.dx - 42).clamp(0.0, box.maxWidth - 84),
      top: (a.headScreenPos.dy - 28).clamp(66.0, box.maxHeight),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(colorInk),
          border: Border.all(
            color: weak ? const Color(0xffffd54f) : const Color(0xffb0bec5),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          weak ? 'WEAK 1.5x' : 'RESIST 0.5x',
          style: TextStyle(
            color: weak ? const Color(0xffffd54f) : const Color(0xffb0bec5),
            fontWeight: FontWeight.w900,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
