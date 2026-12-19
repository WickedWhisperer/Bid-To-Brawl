import 'package:bid_to_brawl/core/constants.dart';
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
    final color = s.isLocalPvp
        ? (s.winnerTeam == 0
              ? const Color(0xff29b6f6)
              : const Color(0xffef5350))
        : s.isVictory
        ? const Color(0xffffd54f)
        : const Color(0xffef5350);
    final title = s.isLocalPvp
        ? 'PLAYER ${s.winnerTeam + 1} WINS!'
        : s.isBossStage && s.isVictory
        ? 'CHAMPION!'
        : s.isVictory
        ? 'VICTORY!'
        : 'DEFEAT';

    return Material(
          color: const Color(0xff090d16).withValues(alpha: .72),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(colorFrame),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: s.isBossStage && s.isVictory
                            ? const Color(0xffffd54f)
                            : const Color(colorInk),
                        width: 3.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (s.isBossStage && s.isVictory
                                      ? const Color(0xffffd54f)
                                      : const Color(colorGoldRim))
                                  .withValues(alpha: .45),
                          blurRadius: 0,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(colorGoldRim),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (s.isBossStage && s.isVictory)
                            const Icon(
                              Icons.emoji_events,
                              color: Color(0xffffd54f),
                              size: 32,
                            ),
                          OutlinedText(
                            text: title,
                            fontSize: 38,
                            fillColor: color,
                            maxLines: 1,
                          ),
                          if (s.isForfeit && !s.isLocalPvp)
                            const Text(
                              'FORFEITED',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          const SizedBox(height: 8),
                          _pill(
                            s.isLocalPvp
                                ? 'LOCAL PVP'
                                : s.isBountySkirmish
                                ? 'BOUNTY SKIRMISH'
                                : s.stageLabel.toUpperCase(),
                          ),
                          const SizedBox(height: 12),
                          _stats(s),
                          if (!s.isLocalPvp &&
                              s.isVictory &&
                              !s.isBossStage) ...[
                            const SizedBox(height: 10),
                            _payout(s),
                          ],
                          if (s.isBossStage && s.isVictory) ...[
                            const SizedBox(height: 10),
                            _boss(s),
                          ],
                          const SizedBox(height: 14),
                          _actions(s),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 220.ms)
        .scale(
          begin: const Offset(.9, .9),
          duration: 220.ms,
          curve: Curves.easeOutBack,
        );
  }

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xff131929),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Color(colorGoldRim),
        fontWeight: FontWeight.w900,
        letterSpacing: .8,
      ),
    ),
  );
  Widget _stats(BattleOutcomeSummary s) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xff131929),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        _stat('TURNS', '${s.turnsTaken}'),
        _stat(s.isLocalPvp ? 'P1 DMG' : 'DMG DEALT', '${s.totalPlayerDamage}'),
        _stat(
          'SURVIVORS',
          '${s.survivingP1Count}/${s.totalP1Count}',
          color: s.totalP1Count > 0 && s.survivingP1Count == s.totalP1Count
              ? const Color(0xff81c784)
              : const Color(0xffffcc80),
        ),
      ],
    ),
  );
  Widget _stat(String label, String value, {Color color = Colors.white}) =>
      Expanded(
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
  Widget _payout(BattleOutcomeSummary s) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xff131929),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        _payRow('STAGE REWARD', '+${s.baseGoldEarned}G'),
        _payRow(
          'ALL SURVIVED BONUS',
          s.bonusGoldEarned > 0 ? '+${s.bonusGoldEarned}G' : '0G',
          muted: s.bonusGoldEarned == 0,
        ),
        const Divider(color: Color(colorGoldRim), height: 12),
        Row(
          children: [
            ElementBadge.icon(GameIconId.coin, size: 22),
            const SizedBox(width: 5),
            Text(
              'TOTAL +${s.totalGoldEarned}G',
              style: const TextStyle(
                color: Color(0xffffd54f),
                fontWeight: FontWeight.w900,
              ),
            ),
            const Spacer(),
            Text(
              'PURSE: ${s.newPlayerGoldBalance}G',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (s.nextKeyId != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElementBadge.icon(GameIconId.key, size: 20),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    '${s.isBountySkirmish ? 'RE-AUCTION' : 'NEXT'}: '
                    '${(s.nextKeyName ?? 'SANCTUM KEY').toUpperCase()}'
                    '${s.isBountySkirmish ? '' : ' AUCTION'}',
                    style: const TextStyle(
                      color: Color(0xff29b6f6),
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
        Text(
          label,
          style: TextStyle(
            color: muted ? Colors.white38 : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: muted ? Colors.white38 : const Color(0xffffd54f),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
  Widget _boss(BattleOutcomeSummary s) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xff131929),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElementBadge.icon(GameIconId.key, size: 22),
            const SizedBox(width: 6),
            const Text(
              'SANCTUM CLEARED · 3/3 KEYS',
              style: TextStyle(
                color: Color(0xffffd54f),
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Dreadmonarch defeated & unlocked in Bestiarium!',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        if (s.ladderWins != null)
          Text(
            'LADDER WINS  ${s.ladderWins}',
            style: const TextStyle(
              color: Color(0xffffd54f),
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    ),
  );
  Widget _actions(BattleOutcomeSummary s) {
    final children = <Widget>[];
    if (s.isLocalPvp) {
      children.add(_button('REMATCH AUCTION', onRematchPvpAuction, gold: true));
      children.add(_button('MAIN MENU', onMainMenu));
    } else if (!s.isVictory) {
      children.add(_button('RETRY STAGE', onRetryStage));
      children.add(_button('MAIN MENU', onMainMenu, danger: true));
    } else if (s.isBountySkirmish) {
      children.add(_button('RE-AUCTION KEY', onKeyReauction, gold: true));
    } else if (s.isBossStage) {
      children.add(_button('NEW RUN', onNewRun, gold: true));
      children.add(_button('MAIN MENU', onMainMenu));
    } else {
      children.add(_button('AUCTION HOUSE', onAuctionHouse, gold: true));
      children.add(_button('LADDER MAP', onLadderMap));
    }
    return LayoutBuilder(
      builder: (context, c) => Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: children
            .map(
              (w) => SizedBox(
                width: c.maxWidth < 390
                    ? c.maxWidth
                    : (c.maxWidth - 8) / (children.length == 1 ? 1 : 2),
                child: w,
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _button(
    String label,
    VoidCallback onPressed, {
    bool gold = false,
    bool danger = false,
  }) => gold
      ? GlossyButton.gold(label: label, onPressed: onPressed)
      : danger
      ? GlossyButton.danger(label: label, onPressed: onPressed)
      : GlossyButton(label: label, onPressed: onPressed);
}
