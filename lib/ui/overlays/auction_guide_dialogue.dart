import 'package:material_ui/material_ui.dart';

/// Highlights the matching rule block and pill badge in [AuctionGuideDialog].
enum AuctionGuideMode {
  monsterDraft,
  pvpBonusLot,
  intermission,
  ladderGate,
}

/// Self-contained Monster Legends-styled rules popup for the Auction House.
///
/// Trigger from the circular `?` button in `AuctionScreen` (passing `onOpen`
/// and `onClose` so `GavelTimer` pauses while reading and resumes cleanly on
/// close, backdrop tap, or back press) or next to the 3-Key Gate on
/// `LadderScreen`.
class AuctionGuideDialog extends StatelessWidget {
  const AuctionGuideDialog({
    super.key,
    this.activeMode,
  });

  final AuctionGuideMode? activeMode;

  static const Color _frameBg = Color(0xFF1B2236);
  static const Color _panelBg = Color(0xFF131929);
  static const Color _ink = Color(0xFF0E1320);
  static const Color _goldRim = Color(0xFFD8C79B);
  static const Color _goldBright = Color(0xFFFFD54F);
  static const Color _goldDark = Color(0xFFF57F17);
  static const Color _blueTop = Color(0xFF29B6F6);
  static const Color _blueBottom = Color(0xFF0277BD);
  static const Color _dangerTop = Color(0xFFEF5350);
  static const Color _dangerBottom = Color(0xFFB71C1C);

  /// Opens the dialog and guarantees [onClose] runs however it is dismissed.
  static Future<void> show(
    BuildContext context, {
    AuctionGuideMode? activeMode,
    VoidCallback? onOpen,
    VoidCallback? onClose,
  }) async {
    onOpen?.call();
    try {
      await showDialog<void>(
        context: context,
        barrierColor: const Color(0xB8090D16),
        builder: (_) => AuctionGuideDialog(activeMode: activeMode),
      );
    } finally {
      onClose?.call();
    }
  }

  String _modeLabel(AuctionGuideMode mode) {
    return switch (mode) {
      AuctionGuideMode.monsterDraft => 'DRAFT AUCTION',
      AuctionGuideMode.pvpBonusLot => 'PVP BONUS LOT',
      AuctionGuideMode.intermission => 'SANCTUM AUCTION',
      AuctionGuideMode.ladderGate => 'BOSS KEY GATE',
    };
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final maxHeight = (screenHeight - 32).clamp(240.0, 620.0);

    final highlightDraft =
        activeMode == AuctionGuideMode.monsterDraft ||
        activeMode == AuctionGuideMode.pvpBonusLot;
    final highlightSanctum =
        activeMode == AuctionGuideMode.intermission ||
        activeMode == AuctionGuideMode.ladderGate;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 640,
            maxHeight: maxHeight,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: _frameBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _ink, width: 3.5),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0xAA000000),
                  offset: Offset(0, 8),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Container(
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _goldRim, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _buildHeader(context),
                  const Divider(height: 1, thickness: 1.5, color: _ink),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const _GuideSection(
                            icon: Icons.gavel_rounded,
                            title: 'How Bidding Works',
                            accent: _blueTop,
                            highlighted: false,
                            bullets: <_BulletData>[
                              _BulletData(
                                'Take turns raising by ',
                                '+25G, +50G, or +100G',
                                '.',
                              ),
                              _BulletData(
                                'Tap ',
                                'PASS',
                                ' to drop out — the other bidder '
                                    'wins the lot immediately.',
                              ),
                              _BulletData(
                                'A ',
                                '10-second clock',
                                ' runs per turn (toggleable in Settings). '
                                    'Running out auto-passes.',
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _GuideSection(
                            icon: Icons.groups_rounded,
                            title: 'Monster Draft (1,000G each)',
                            accent: _goldBright,
                            highlighted: highlightDraft,
                            bullets: const <_BulletData>[
                              _BulletData(
                                '',
                                '6 monsters',
                                ' go under the gavel; each team must win '
                                    'exactly 3.',
                              ),
                              _BulletData(
                                'Safety Reserve: ',
                                '50G stays locked',
                                ' per empty slot. Remaining '
                                    'monsters auto-assign '
                                    'when slots match lots.',
                              ),
                              _BulletData(
                                'Single-Player Twist: ',
                                'AI Rival buys return',
                                ' as your Stage 3 opponents.',
                              ),
                              _BulletData(
                                'Local PvP Twist: ',
                                'Leftover Gold',
                                ' bids on 1 bonus team Rune before the fight.',
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _GuideSection(
                            icon: Icons.vpn_key_rounded,
                            title: 'Sanctum Auctions (Between Stages)',
                            accent: _goldDark,
                            highlighted: highlightSanctum,
                            bullets: const <_BulletData>[
                              _BulletData(
                                'Earn Gold per win: ',
                                '+300G / +350G / +400G',
                                ' (+50G bonus if all 3 monsters survive).',
                              ),
                              _BulletData(
                                'Each intermission auctions ',
                                '3 lots vs. The Broker',
                                ': a Sanctum Key, a permanent Team Rune, and '
                                    'a Consumable.',
                              ),
                              _BulletData(
                                'Boss Gate: ',
                                'Collect all 3 Keys',
                                ' (Ember, Tide, Dawn) to unlock Dreadmonarch.',
                              ),
                              _BulletData(
                                'Lost a Key? ',
                                'Bounty Skirmish (+200G)',
                                ' on the Ladder Map triggers a fast retry '
                                    'auction for it.',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    child: _GotItButton(
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final baseHeader =
        (Theme.of(context).textTheme.titleLarge ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w900,
          fontSize: 22,
          letterSpacing: 0.6,
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: const BoxDecoration(
        color: _panelBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[_goldBright, _goldDark],
              ),
              border: Border.all(color: _ink, width: 2.5),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: _ink,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: <Widget>[
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _OutlinedHeaderText(
                    text: 'AUCTION HOUSE GUIDE',
                    style: baseHeader,
                  ),
                ),
                if (activeMode != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[_goldBright, _goldDark],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _ink, width: 2),
                    ),
                    child: Text(
                      _modeLabel(activeMode!),
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Close Guide',
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[_dangerTop, _dangerBottom],
                  ),
                  border: Border.all(color: _ink, width: 2.5),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x66000000),
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutlinedHeaderText extends StatelessWidget {
  const _OutlinedHeaderText({
    required this.text,
    required this.style,
  });

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Text(
          text,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = AuctionGuideDialog._ink,
          ),
        ),
        Text(
          text,
          style: style.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

class _GuideSection extends StatelessWidget {
  const _GuideSection({
    required this.icon,
    required this.title,
    required this.accent,
    required this.highlighted,
    required this.bullets,
  });

  final IconData icon;
  final String title;
  final Color accent;
  final bool highlighted;
  final List<_BulletData> bullets;

  @override
  Widget build(BuildContext context) {
    final bodyStyle =
        (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
          color: const Color(0xFFE3EAF6),
          fontSize: 13.5,
          height: 1.32,
          fontWeight: FontWeight.w600,
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: highlighted
            ? AuctionGuideDialog._goldBright.withValues(alpha: 0.12)
            : AuctionGuideDialog._panelBg.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted
              ? AuctionGuideDialog._goldBright
              : AuctionGuideDialog._goldRim.withValues(alpha: 0.35),
          width: highlighted ? 2 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: highlighted
                        ? AuctionGuideDialog._goldBright
                        : Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              if (highlighted)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AuctionGuideDialog._goldBright.withValues(
                      alpha: 0.22,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AuctionGuideDialog._goldBright,
                      width: 1,
                    ),
                  ),
                  child: const Text(
                    'NOW ACTIVE',
                    style: TextStyle(
                      color: AuctionGuideDialog._goldBright,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (final _BulletData b in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Container(
                      width: 5.5,
                      height: 5.5,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: bodyStyle,
                        children: <InlineSpan>[
                          if (b.prefix.isNotEmpty) TextSpan(text: b.prefix),
                          TextSpan(
                            text: b.highlight,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextSpan(text: b.suffix),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BulletData {
  const _BulletData(this.prefix, this.highlight, this.suffix);

  final String prefix;
  final String highlight;
  final String suffix;
}

class _GotItButton extends StatefulWidget {
  const _GotItButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_GotItButton> createState() => _GotItButtonState();
}

class _GotItButtonState extends State<_GotItButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Container(
          constraints: const BoxConstraints(minWidth: 168, minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                AuctionGuideDialog._blueTop,
                AuctionGuideDialog._blueBottom,
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AuctionGuideDialog._ink, width: 3),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0x99000000),
                offset: Offset(0, _pressed ? 1 : 4),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Positioned(
                top: 0,
                left: 6,
                right: 6,
                height: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const Text(
                'GOT IT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  shadows: <Shadow>[
                    Shadow(
                      color: AuctionGuideDialog._ink,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
