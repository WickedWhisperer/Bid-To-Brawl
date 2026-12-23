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
                                        child: _roster(horizontal: true),
                                      ),
                                      Expanded(child: _details(compact: true)),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      SizedBox(
                                        width: (constraints.maxWidth * 0.29)
                                            .clamp(220.0, 320.0),
                                        child: _roster(),
                                      ),
                                      Expanded(
                                        child: _details(compact: false),
                                      ),
                                    ],
                                  ))
                          : _ledger(compact),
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

  Widget _roster({bool horizontal = false}) {
    final list = monsters;
    return Container(
      margin: EdgeInsets.fromLTRB(10, 10, horizontal ? 10 : 5, 10),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppPalette.panelBase.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.gold, width: 2),
        boxShadow: const [
          BoxShadow(color: AppPalette.ink, offset: Offset(0, 4), blurRadius: 0),
        ],
      ),
      child: ListView.builder(
        scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
        itemCount: list.length,
        itemBuilder: (_, index) {
          final monster = list[index];
          final locked = monster.isBoss && !widget.settingsStore.bossUnlocked;
          final active = index == _selected;
          final accent = locked
              ? AppPalette.elSpecial
              : Color(monster.element.colorHex);
          return GestureDetector(
            onTap: () {
              if (locked) {
                widget.audioService.playUiLocked();
              } else {
                widget.audioService.playUiClick();
              }
              setState(() {
                _selected = index;
                _move = 0;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: horizontal ? 184 : null,
              height: horizontal ? null : 70,
              margin: const EdgeInsets.all(4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                gradient: active
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(AppPalette.panelLift, accent, 0.24)!,
                          AppPalette.panelDeep,
                        ],
                      )
                    : null,
                color: active ? null : AppPalette.panelDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: active ? AppPalette.gold : const Color(0x664F74B3),
                  width: active ? 2.4 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  if (locked)
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppPalette.ink,
                        border: Border.all(
                          color: AppPalette.elSpecial,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: AppPalette.elSpecial,
                        size: 22,
                      ),
                    )
                  else
                    _portrait(monster, 46),
                  const SizedBox(width: 8),
                  if (!locked) ElementBadge.element(monster.element, size: 24),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          locked ? '???' : monster.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: gameTextStyles.display.copyWith(
                            fontSize: 15.5,
                            color: locked
                                ? AppPalette.textMuted
                                : AppPalette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          monster.isBoss
                              ? 'FINAL BOSS'
                              : monster.role.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: gameTextStyles.body.copyWith(
                            color: locked
                                ? AppPalette.elSpecial
                                : AppPalette.goldBright,
                            fontWeight: FontWeight.w800,
                            fontSize: 9.5,
                            letterSpacing: 0.4,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _details({required bool compact}) {
    final list = monsters;
    if (list.isEmpty) {
      return const SizedBox.shrink();
    }
    final monster = list[_selected.clamp(0, list.length - 1)];
    final locked = monster.isBoss && !widget.settingsStore.bossUnlocked;
    final accent = locked
        ? AppPalette.elSpecial
        : Color(monster.element.colorHex);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(compact ? 10 : 8, 10, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: BoxConstraints(minHeight: compact ? 158 : 190),
            padding: EdgeInsets.all(compact ? 12 : 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(AppPalette.panelLift, accent, 0.22)!,
                  AppPalette.panelBase,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: locked ? AppPalette.elSpecial : AppPalette.gold,
                width: 2.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppPalette.ink,
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Center(
                    child: locked
                        ? _lockedPedestal(compact ? 102 : 126)
                        : _liveMonsterShowcase(
                            monster,
                            compact ? 116 : 150,
                          ),
                  ),
                ),
                SizedBox(width: compact ? 10 : 16),
                Expanded(
                  flex: 6,
                  child: locked ? _lockedDetails() : _identity(monster),
                ),
              ],
            ),
          ),
          if (!locked) ...[
            _stats(monster, compact),
            _matchups(monster),
            _moves(monster, compact),
          ],
        ],
      ),
    );
  }

  Widget _lockedPedestal(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          AppPalette.elSpecial.withValues(alpha: 0.36),
          AppPalette.ink.withValues(alpha: 0.9),
        ],
      ),
      border: Border.all(color: AppPalette.elSpecial, width: 3),
    ),
    child: Icon(
      Icons.lock_rounded,
      size: size * 0.48,
      color: AppPalette.goldBright,
    ),
  );

  Widget _liveMonsterShowcase(MonsterDef monster, double size) {
    final accent = Color(monster.element.colorHex);
    final winged = _isWinged(monster);
    return RepaintBoundary(
      child: SizedBox(
        width: size + 24,
        height: size + 20,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: size * 0.92,
              height: size * 0.92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: 0.42),
                    accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _breath,
              builder: (context, child) {
                final wave = math.sin(_breath.value * math.pi * 2);
                final scaleY = 1.0 + wave * IdleMotion.scaleYAmp;
                final scaleX = 1.0 - wave * IdleMotion.scaleXAmp;
                final bob = winged ? -wave * IdleMotion.bobPx * 2.2 : 0.0;
                final shadowScale = 1.0 - wave * IdleMotion.shadowScaleAmp;
                return Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned(
                      bottom: 4,
                      child: Transform.scale(
                        scaleX: shadowScale,
                        child: Container(
                          width: size * CombatLayout.shadowWidthRatio,
                          height: size * CombatLayout.shadowHeightRatio,
                          decoration: BoxDecoration(
                            color: AppPalette.ink.withValues(
                              alpha: CombatLayout.shadowOpacity,
                            ),
                            borderRadius: BorderRadius.circular(size),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Transform.translate(
                        offset: Offset(0, bob),
                        child: Transform.scale(
                          scaleX: scaleX,
                          scaleY: scaleY,
                          alignment: Alignment.bottomCenter,
                          child: child,
                        ),
                      ),
                    ),
                  ],
                );
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(monster.id),
                  child: _portrait(monster, size),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lockedDetails() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const OutlinedText(
        text: '???',
        fontSize: 32,
        fillColor: AppPalette.goldBright,
      ),
      const SizedBox(height: 6),
      _pill(
        'SEALED IN STORM SANCTUM',
        color: AppPalette.textPrimary,
        bg: AppPalette.elSpecial.withValues(alpha: 0.25),
        border: AppPalette.elSpecial,
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppPalette.panelDeep,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppPalette.glassRim),
        ),
        child: Text(
          'Collect all 3 Sanctum Keys (Ember, Tide, Dawn) in Ladder Auctions '
          'and defeat the Final Boss on Stage 4 to unlock this entry.',
          style: gameTextStyles.body.copyWith(
            fontSize: 12.5,
            color: AppPalette.textSecondary,
          ),
        ),
      ),
    ],
  );

  Widget _identity(MonsterDef monster) {
    final accent = Color(monster.element.colorHex);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedText(
          text: monster.name,
          fontSize: 29,
          strokeWidth: 3.2,
          fillColor: AppPalette.textPrimary,
          textAlign: TextAlign.left,
          maxLines: 1,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ElementBadge.element(monster.element, size: 28, framed: true),
            _pill(
              monster.role.toUpperCase(),
              color: AppPalette.textPrimary,
              bg: accent.withValues(alpha: 0.28),
              border: accent,
            ),
            if (monster.permanentStunImmune)
              _pill(
                'STUN IMMUNE',
                color: AppPalette.shield,
                border: AppPalette.shield,
              ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          monster.flavorTitle,
          style: gameTextStyles.body.copyWith(
            color: AppPalette.goldBright,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: AppPalette.panelDeep.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppPalette.glassRim.withValues(alpha: 0.7),
            ),
          ),
          child: Text(
            monster.bio.trim().isEmpty
                ? 'Battle-ready challenger of the Bid to Brawl arena.'
                : monster.bio,
            style: gameTextStyles.body.copyWith(
              color: AppPalette.textSecondary,
              fontSize: 12,
              height: 1.32,
            ),
          ),
        ),
      ],
    );
  }

  Widget _portrait(MonsterDef monster, double size) => SizedBox(
    width: size,
    height: size,
    child: Image.asset(
      monster.spritePath,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(monster.element.colorHex).withValues(alpha: 0.25),
          border: Border.all(color: Color(monster.element.colorHex), width: 3),
        ),
        child: Center(
          child: ElementBadge.element(monster.element, size: size * 0.48),
        ),
      ),
    ),
  );

  Widget _stats(MonsterDef monster, bool compact) {
    final maxHp = monsters
        .where((e) => !e.isBoss || widget.settingsStore.bossUnlocked)
        .map((e) => e.hp)
        .fold<int>(420, (a, b) => a > b ? a : b);
    final stats = [
      ('HP', monster.hp, math.max(maxHp, monster.hp), AppPalette.hpHigh),
      ('ATK', monster.atk, math.max(180, monster.atk), AppPalette.critGlow),
      ('SPD', monster.spd, math.max(150, monster.spd), AppPalette.stamina),
      ('STAM', monster.stam, math.max(100, monster.stam), AppPalette.gold),
    ];
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppPalette.panelBase,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.glassRim, width: 1.5),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final twoCol = box.maxWidth < 560;
          final cellWidth = twoCol
              ? (box.maxWidth - 14) / 2
              : (box.maxWidth - 42) / 4;
          return Wrap(
            spacing: 14,
            runSpacing: 8,
            children: stats.map((stat) {
              final ratio = (stat.$2 / stat.$3).clamp(0.0, 1.0);
              return SizedBox(
                width: cellWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          stat.$1,
                          style: gameTextStyles.body.copyWith(
                            color: AppPalette.textMuted,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                            letterSpacing: 0.5,
                            height: 1.0,
                          ),
                        ),
                        Text(
                          '${stat.$2}',
                          style: gameTextStyles.stat.copyWith(
                            color: stat.$4,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 11,
                      decoration: BoxDecoration(
                        color: AppPalette.panelDeep,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: AppPalette.ink, width: 1.6),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5.4),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: ratio,
                              child: ColoredBox(color: stat.$4),
                            ),
                            Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                height: 3,
                                color: const Color(0x55FFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _matchups(MonsterDef monster) {
    const elements = ElementType.values;
    final strong = elements
        .where(
          (e) =>
              widget.gameData.getElementMultiplier(monster.element, e) >= 1.5,
        )
        .toList();
    final weak = elements
        .where(
          (e) =>
              widget.gameData.getElementMultiplier(e, monster.element) >= 1.5,
        )
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 10,
        runSpacing: 6,
        children: [
          _matchGroup('STRONG VS', strong, AppPalette.ctaGreenTop),
          _matchGroup('WEAK TO', weak, AppPalette.ctaRedTop),
        ],
      ),
    );
  }

  Widget _matchGroup(
    String label,
    List<ElementType> elements,
    Color labelColor,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppPalette.panelDeep,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: labelColor.withValues(alpha: 0.5), width: 1.4),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: gameTextStyles.body.copyWith(
            color: labelColor,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            height: 1.0,
          ),
        ),
        const SizedBox(width: 8),
        if (elements.isEmpty)
          Text(
            '\u2014',
            style: gameTextStyles.body.copyWith(color: AppPalette.textMuted),
          )
        else
          ...elements.map(
            (e) => Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ElementBadge.element(e, size: 24, framed: true),
            ),
          ),
      ],
    ),
  );

  Widget _moves(MonsterDef monster, bool compact) {
    final moves = widget.gameData.getMovesForMonster(monster);
    final selected = moves[_move.clamp(0, moves.length - 1)];
    final moveColor = Color(selected.element.colorHex);
    final chips = _effectChips(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'MOVE KIT',
            style: gameTextStyles.display.copyWith(
              color: AppPalette.goldBright,
              fontSize: 16,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (var index = 0; index < moves.length; index++)
              SizedBox(
                width: compact ? 116 : 128,
                child: SkillCard(
                  move: moves[index],
                  currentStamina: 100,
                  cooldownRemaining: 0,
                  isSelected: index == _move,
                  onTap: () {
                    widget.audioService.playUiClick();
                    setState(() => _move = index);
                  },
                  minHeight: 78,
                ),
              ),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            color: AppPalette.panelBase,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppPalette.gold, width: 1.8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Color.lerp(AppPalette.panelLift, moveColor, 0.25),
                  border: const Border(
                    bottom: BorderSide(color: AppPalette.ink, width: 1.5),
                  ),
                ),
                child: Row(
                  children: [
                    ElementBadge.element(
                      selected.element,
                      size: 26,
                      framed: true,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        selected.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: gameTextStyles.display.copyWith(
                          color: AppPalette.textPrimary,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _pill(
                      '${selected.powerMult}x \u2022 '
                      '${selected.staminaCost} STA \u2022 '
                      'CD ${selected.cooldown}',
                      bg: AppPalette.ink,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (chips.isNotEmpty) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: chips
                            .map(
                              (c) => _pill(
                                c.$1,
                                color: c.$2,
                                border: c.$2.withValues(alpha: 0.7),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 7),
                    ],
                    Text(
                      selected.description,
                      style: gameTextStyles.body.copyWith(
                        color: AppPalette.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<(String, Color)> _effectChips(MoveDef move) => [
    if (move.statusChance > 0)
      (
        '${(move.statusType?.name ?? 'status').toUpperCase()} '
            '${(move.statusChance * 100).round()}%',
        AppPalette.critGlow,
      ),
    if (move.healPercent > 0)
      ('HEAL ${(move.healPercent * 100).round()}%', AppPalette.healPop),
    if (move.shieldPercent > 0)
      ('SHIELD ${(move.shieldPercent * 100).round()}%', AppPalette.shield),
    if (move.staminaRestore > 0)
      ('+${move.staminaRestore} STAMINA', AppPalette.stamina),
  ];

  Widget _ledger(bool compact) {
    final items = widget.gameData.itemsById.values.toList();
    final discovered = _discoveredMonsters;
    final total = _totalMonsters;
    final stats = [
      ('LADDER WINS', '${widget.settingsStore.ladderWins}', GameIconId.key),
      ('LOCAL PVP', '${widget.settingsStore.pvpPlayed}', GameIconId.gavel),
      (\n        'HIGHEST BID',\n        '${widget.settingsStore.highestBidPaid}G',\n        GameIconId.coin,\n      ),
      ('BESTIARIUM', '$discovered/$total', GameIconId.key),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: stats
                .map(
                  (stat) => Container(
                    width: compact ? 150 : 194,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.panelBase,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppPalette.gold, width: 1.8),
                    ),
                    child: Row(
                      children: [
                        ElementBadge.icon(stat.$3, size: 28),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stat.$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: gameTextStyles.caption.copyWith(
                                  color: AppPalette.goldBright,
                                  fontSize: 9.5,
                                ),
                              ),
                              Text(
                                stat.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: gameTextStyles.display.copyWith(
                                  color: AppPalette.textPrimary,
                                  fontSize: 19,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                for (final (index, label) in [
                  (0, 'AUCTION LOG'),
                  (1, 'VAULT REFERENCE'),
                ]) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _ledgerSection = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: _ledgerSection == index
                              ? AppPalette.headerTealBot
                              : AppPalette.panelDeep,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: _ledgerSection == index
                                ? AppPalette.gold
                                : AppPalette.glassRim,
                            width: _ledgerSection == index ? 2 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: gameTextStyles.display.copyWith(
                              color: AppPalette.textPrimary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        Expanded(
          child: compact
              ? (_ledgerSection == 0 ? _logs() : _items(items))
              : Row(
                  children: [
                    Expanded(flex: 52, child: _logs()),
                    Expanded(flex: 48, child: _items(items)),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _logs() => _ledgerPanel(
    'RECENT AUCTION LOG',
    widget.settingsStore.recentAuctionLogs.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No auctions recorded yet. Win a Monster Draft or Sanctum '
                'Auction to fill your ledger!',
                textAlign: TextAlign.center,
                style: gameTextStyles.body.copyWith(
                  color: AppPalette.textMuted,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
            itemCount: widget.settingsStore.recentAuctionLogs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final row = widget.settingsStore.recentAuctionLogs.reversed
                  .elementAt(index);
              return Container(
                constraints: const BoxConstraints(minHeight: 58),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.panelDeep,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x554F74B3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ElementBadge.icon(GameIconId.gavel, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        row,
                        softWrap: true,
                        style: gameTextStyles.body.copyWith(
                          color: AppPalette.textPrimary,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
  );

  Widget _items(List<ItemDef> items) => _ledgerPanel(
    'VAULT REFERENCE',
    ListView(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
      children: [
        for (final kind in ItemKind.values) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 9),
            child: Text(
              kind == ItemKind.sanctumKey
                  ? 'SANCTUM KEYS'
                  : kind == ItemKind.rune
                  ? 'TEAM RUNES'
                  : 'CONSUMABLES',
              style: gameTextStyles.display.copyWith(
                color: AppPalette.goldBright,
                fontSize: 14.5,
                letterSpacing: 0.6,
              ),
            ),
          ),
          for (final item in items.where((i) => i.kind == kind))
            Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppPalette.panelDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x554F74B3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    item.iconPath,
                    width: 42,
                    height: 42,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.stars_rounded,
                      color: AppPalette.gold,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: gameTextStyles.display.copyWith(
                            color: AppPalette.textPrimary,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.statTag} • Opens: ${item.startBid}G',
                          style: gameTextStyles.body.copyWith(
                            color: AppPalette.goldBright,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.description,
                          softWrap: true,
                          style: gameTextStyles.body.copyWith(
                            color: AppPalette.textSecondary,
                            fontSize: 12.5,
                            height: 1.3,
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
    ),
  );

  Widget _ledgerPanel(String title, Widget child) => Container(
    margin: const EdgeInsets.all(10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppPalette.panelBase.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppPalette.gold, width: 2),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            title,
            style: gameTextStyles.display.copyWith(
              color: AppPalette.goldBright,
              fontSize: 17,
              letterSpacing: 0.7,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}
