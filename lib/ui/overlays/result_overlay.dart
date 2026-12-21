import 'dart:math' as math;

import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/glossy_button.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class BattleOutcomeSummary {
  const BattleOutcomeSummary({
    required this.isVictory,
    required this.isForfeit,
    required this.isLocalPvp,
    required this.isBountySkirmish,
    required this.isBossStage,
    required this.winnerTeam,
    required this.stageLabel,
    required this.turnsTaken,
    required this.totalPlayerDamage,
    required this.survivingP1Count,
    required this.totalP1Count,
    required this.baseGoldEarned,
    required this.bonusGoldEarned,
    required this.totalGoldEarned,
    required this.newPlayerGoldBalance,
    required this.nextKeyId,
    required this.nextKeyName,
    required this.ownedKeysCount,
    required this.bossGateUnlocked,
    this.ladderWins,
  });

  final bool isVictory;
  final bool isForfeit;
  final bool isLocalPvp;
  final bool isBountySkirmish;
  final bool isBossStage;
  final int winnerTeam;
  final int turnsTaken;
  final int totalPlayerDamage;
  final int survivingP1Count;
  final int totalP1Count;
  final int baseGoldEarned;
  final int bonusGoldEarned;
  final int totalGoldEarned;
  final int newPlayerGoldBalance;
  final String stageLabel;
  final String? nextKeyId;
  final String? nextKeyName;
  final int ownedKeysCount;
  final bool bossGateUnlocked;
  final int? ladderWins;
}

class ResultOverlay extends StatelessWidget {
  const ResultOverlay({
    super.key,
    required this.summary,
    required this.onAuctionHouse,
    required this.onKeyReauction,
    required this.onRetryStage,
    required this.onRematchPvpAuction,
    required this.onLadderMap,
    required this.onNewRun,
    required this.onMainMenu,
  });

  final BattleOutcomeSummary summary;
  final VoidCallback onAuctionHouse;
  final VoidCallback onKeyReauction;
  final VoidCallback onRetryStage;
  final VoidCallback onRematchPvpAuction;
  final VoidCallback onLadderMap;
  final VoidCallback onNewRun;
  final VoidCallback onMainMenu;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final champion = s.isBossStage && s.isVictory;
    final showSunburst = s.isVictory || s.isLocalPvp;
    final borderColor = s.isLocalPvp
        ? (s.winnerTeam == 0 ? AppPalette.ctaBlueTop : AppPalette.ctaRedTop)
        : s.isVictory
        ? AppPalette.gold
        : AppPalette.ctaRedTop;
    final titleColor = s.isLocalPvp
        ? AppPalette.textPrimary
        : s.isVictory
        ? AppPalette.goldBright
        : const Color(0xFFFFB2AE);
    final title = s.isLocalPvp
        ? 'PLAYER ${s.winnerTeam + 1} WINS!'
        : champion
        ? 'CHAMPION!'
        : s.isVictory
        ? 'VICTORY!'
        : 'DEFEAT';
    final closeAction = s.isLocalPvp || s.isBossStage
        ? onMainMenu
        : onLadderMap;

    return Material(
      color: const Color(0xB806121A),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 460;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: compact ? 14 : 22,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child:
                      Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 18),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppPalette.ink,
                                    width: 3.2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xCC060A14),
                                      offset: Offset(0, 6),
                                      blurRadius: 0,
                                    ),
                                  ],
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(17),
                                    border: Border.all(
                                      color: borderColor,
                                      width: 3.0,
                                    ),
                                    color: AppPalette.panelBase,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: CustomPaint(
                                      painter: showSunburst
                                          ? const _SunburstPainter()
                                          : null,
                                      child: Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          compact ? 14 : 18,
                                          compact ? 28 : 34,
                                          compact ? 14 : 18,
                                          compact ? 14 : 18,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (champion)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 4,
                                                ),
                                                child: Icon(
                                                  Icons.emoji_events_rounded,
                                                  color: AppPalette.goldBright,
                                                  size: compact ? 26 : 32,
                                                ),
                                              ),
                                            if (s.isForfeit && !s.isLocalPvp)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 4,
                                                ),
                                                child: Text(
                                                  'FORFEITED',
                                                  style: gameTextStyles.caption
                                                      .copyWith(
                                                        color: AppPalette
                                                            .textPrimary,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        letterSpacing: 1.6,
                                                      ),
                                                ),
                                              ),
                                            _pill(
                                              s.isLocalPvp
                                                  ? 'LOCAL PVP'
                                                  : s.isBountySkirmish
                                                  ? 'BOUNTY SKIRMISH'
                                                  : s.stageLabel.toUpperCase(),
                                            ),
                                            SizedBox(height: compact ? 8 : 12),
                                            _stats(s, compact: compact),
                                            if (!s.isLocalPvp &&
                                                s.isVictory &&
                                                !s.isBossStage) ...[
                                              SizedBox(
                                                height: compact ? 7 : 10,
                                              ),
                                              _payout(s, compact: compact),
                                            ],
                                            if (champion) ...[
                                              SizedBox(
                                                height: compact ? 7 : 10,
                                              ),
                                              _boss(s, compact: compact),
                                            ],
                                            SizedBox(height: compact ? 10 : 14),
                                            _actions(s, compact: compact),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 20 : 28,
                                    vertical: compact ? 5 : 7,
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
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: borderColor,
                                      width: 2.6,
                                    ),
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
                                      text: title,
                                      fontSize: compact ? 24 : 30,
                                      strokeWidth: 3.2,
                                      fillColor: titleColor,
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 2,
                                right: -12,
                                child: GlossyIconButton.close(
                                  tooltip: s.isLocalPvp || s.isBossStage
                                      ? 'Main Menu'
                                      : 'Ladder Map',
                                  size: 36,
                                  onPressed: closeAction,
                                ),
                              ),
                            ],
                          )
                          .animate()
                          .fadeIn(duration: 220.ms)
                          .scale(
                            begin: const Offset(0.92, 0.92),
                            duration: 240.ms,
                            curve: Curves.easeOutBack,
                          ),
                ),
              ),
            );
          },
        ),
      ),
    ).animate().fadeIn(duration: 180.ms);
  }

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    decoration: BoxDecoration(
      color: AppPalette.headerTealBot.withValues(alpha: 0.90),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppPalette.gold, width: 1.4),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gameTextStyles.caption.copyWith(
        color: AppPalette.goldBright,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.9,
      ),
    ),
  );

  Widget _stats(BattleOutcomeSummary s, {required bool compact}) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: 10,
      vertical: compact ? 7 : 10,
    ),
    decoration: BoxDecoration(
      color: AppPalette.headerTealBot.withValues(alpha: 0.90),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppPalette.ink, width: 2.0),
    ),
    child: Row(
      children: [
        _stat('TURNS', '${s.turnsTaken}', compact: compact),
        _stat(
          s.isLocalPvp ? 'P1 DMG' : 'DMG DEALT',
          '${s.totalPlayerDamage}',
          compact: compact,
        ),
        _stat(
          'SURVIVORS',
          '${s.survivingP1Count}/${s.totalP1Count}',
          compact: compact,
          color: s.totalP1Count > 0 && s.survivingP1Count == s.totalP1Count
              ? AppPalette.ctaGreenTop
              : AppPalette.goldBright,
        ),
      ],
    ),
  );

  Widget _stat(
    String label,
    String value, {
    required bool compact,
    Color color = AppPalette.textPrimary,
  }) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: gameTextStyles.caption.copyWith(
            color: AppPalette.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: gameTextStyles.stat.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 16 : 19,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _payout(BattleOutcomeSummary s, {required bool compact}) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(compact ? 8 : 10),
    decoration: BoxDecoration(
      color: AppPalette.headerTealBot.withValues(alpha: 0.90),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppPalette.ink, width: 2.0),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _payRow('STAGE REWARD', '+${s.baseGoldEarned}G'),
        _payRow(
          'ALL SURVIVED BONUS',
          s.bonusGoldEarned > 0 ? '+${s.bonusGoldEarned}G' : '0G',
          muted: s.bonusGoldEarned == 0,
        ),
        Divider(
          color: AppPalette.gold.withValues(alpha: 0.55),
          height: compact ? 10 : 12,
        ),
        Row(
          children: [
            ElementBadge.icon(
              GameIconId.coin,
              size: compact ? 20 : 22,
              framed: true,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'TOTAL +${s.totalGoldEarned}G',
                  style: gameTextStyles.stat.copyWith(
                    color: AppPalette.goldBright,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 13 : 14.5,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'PURSE: ${s.newPlayerGoldBalance}G',
                  style: gameTextStyles.stat.copyWith(
                    color: AppPalette.textSecondary,
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (s.nextKeyId != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElementBadge.icon(
                  GameIconId.key,
                  size: compact ? 18 : 20,
                  framed: true,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${s.isBountySkirmish ? 'RE-AUCTION' : 'NEXT'}: '
                    '${(s.nextKeyName ?? 'SANCTUM KEY').toUpperCase()}'
                    '${s.isBountySkirmish ? '' : ' AUCTION'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: gameTextStyles.caption.copyWith(
                      color: AppPalette.ctaBlueTop,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _payRow(String label, String value, {bool muted = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: gameTextStyles.caption.copyWith(
              color: muted
                  ? AppPalette.textSecondary.withValues(alpha: 0.48)
                  : AppPalette.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: gameTextStyles.stat.copyWith(
            color: muted
                ? AppPalette.textSecondary.withValues(alpha: 0.48)
                : AppPalette.goldBright,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _boss(BattleOutcomeSummary s, {required bool compact}) {
    final headline = s.bossGateUnlocked || s.ownedKeysCount >= 3
        ? 'SANCTUM CLEARED \u2022 3/3 KEYS'
        : 'SANCTUM CLEARED';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 8 : 10),
      decoration: BoxDecoration(
        color: AppPalette.headerTealBot.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.gold, width: 1.6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElementBadge.icon(
                GameIconId.key,
                size: compact ? 18 : 22,
                framed: true,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: gameTextStyles.display.copyWith(
                    color: AppPalette.goldBright,
                    fontSize: compact ? 13 : 14.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Dreadmonarch defeated & unlocked in Bestiarium!',
            textAlign: TextAlign.center,
            style: gameTextStyles.body.copyWith(
              color: AppPalette.textSecondary,
              fontSize: compact ? 11.5 : 12.5,
            ),
          ),
          if (s.ladderWins != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'LADDER WINS: ${s.ladderWins}',
                style: gameTextStyles.stat.copyWith(
                  color: AppPalette.goldBright,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _actions(BattleOutcomeSummary s, {required bool compact}) {
    final minH = compact ? 42.0 : 46.0;
    final buttons = <Widget>[];
    if (s.isLocalPvp) {
      buttons.add(
        _btn('REMATCH AUCTION', onRematchPvpAuction, minH, gold: true),
      );
      buttons.add(_btn('MAIN MENU', onMainMenu, minH, steel: true));
    } else if (!s.isVictory) {
      buttons.add(_btn('RETRY STAGE', onRetryStage, minH, gold: true));
      buttons.add(
        s.isBossStage
            ? _btn('MAIN MENU', onMainMenu, minH, steel: true)
            : _btn('LADDER MAP', onLadderMap, minH, steel: true),
      );
    } else if (s.isBountySkirmish) {
      buttons.add(_btn('RE-AUCTION KEY', onKeyReauction, minH, gold: true));
    } else if (s.isBossStage) {
      buttons.add(_btn('NEW RUN', onNewRun, minH, gold: true));
      buttons.add(_btn('MAIN MENU', onMainMenu, minH, steel: true));
    } else {
      buttons.add(_btn('AUCTION HOUSE', onAuctionHouse, minH, gold: true));
      buttons.add(_btn('LADDER MAP', onLadderMap, minH, steel: true));
    }
    if (buttons.length == 1) {
      return buttons.first;
    }
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 360) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              buttons[0],
              const SizedBox(height: 8),
              buttons[1],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: buttons[0]),
            const SizedBox(width: 10),
            Expanded(child: buttons[1]),
          ],
        );
      },
    );
  }

  Widget _btn(
    String label,
    VoidCallback onPressed,
    double minHeight, {
    bool gold = false,
    bool steel = false,
  }) {
    if (gold) {
      return GlossyButton.gold(
        label: label,
        minHeight: minHeight,
        onPressed: onPressed,
      );
    }
    if (steel) {
      return GlossyButton.steel(
        label: label,
        minHeight: minHeight,
        onPressed: onPressed,
      );
    }
    return GlossyButton(
      label: label,
      minHeight: minHeight,
      onPressed: onPressed,
    );
  }
}

class _SunburstPainter extends CustomPainter {
  const _SunburstPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = Offset(size.width / 2, size.height * 0.42);
    final radius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [AppPalette.sunburstInner, AppPalette.sunburstOuter],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 0.58)),
    );

    const rayCount = 16;
    const step = (math.pi * 2) / rayCount;
    final rayPaint = Paint()..color = const Color(0x36FFF3B8);
    for (var i = 0; i < rayCount; i++) {
      final a0 = i * step;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + radius * math.cos(a0),
          center.dy + radius * math.sin(a0),
        )
        ..lineTo(
          center.dx + radius * math.cos(a0 + step * 0.46),
          center.dy + radius * math.sin(a0 + step * 0.46),
        )
        ..close();
      canvas.drawPath(path, rayPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
