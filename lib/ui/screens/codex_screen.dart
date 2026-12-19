import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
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
import 'package:flutter_animate/flutter_animate.dart';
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

class _CodexScreenState extends State<CodexScreen> {
  int _tab = 0;
  int _selected = 0;
  int _move = 0;

  static const gold = Color(0xffffd54f);
  static const ink = Color(0xff0e1320);
  static const panel = Color(0xff1b2236);
  static const rim = Color(0xffd8c79b);

  List<MonsterDef> get monsters => [
    ...widget.gameData.playableMonsters,
    ...widget.gameData.monstersById.values.where((monster) => monster.isBoss),
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialLedgerTab ? 1 : 0;
    widget.audioService.playMusic(MusicTrack.menu);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        _back();
      }
    },
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 850;
        return SafeArea(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff121a2b), Color(0xff080d18)],
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 66,
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      GlossyIconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: _back,
                        tooltip: 'Back',
                      ),
                      const SizedBox(width: 12),
                      const OutlinedText(text: 'BESTIARIUM', fontSize: 25),
                      const Spacer(),
                      _tabButton('MONSTERS', 0),
                      const SizedBox(width: 8),
                      _tabButton('LEDGER', 1),
                      const Spacer(),
                      _pill(
                        // ignore: lines_longer_than_80_chars
                        '${widget.settingsStore.bossUnlocked ? 7 : 6}/7 DISCOVERED',
                      ),
                      const SizedBox(width: 8),
                      GlossyIconButton(
                        icon: const Text(
                          '?',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        ),
                        onPressed: () => AuctionGuideDialog.show(context),
                        tooltip: 'Auction guide',
                      ),
                      const SizedBox(width: 14),
                    ],
                  ),
                ),
                Expanded(
                  child: _tab == 0
                      ? compact
                            ? Column(
                                children: [
                                  SizedBox(
                                    height: 124,
                                    child: _roster(horizontal: true),
                                  ),
                                  Expanded(child: _details()),
                                ],
                              )
                            : Row(
                                children: [
                                  SizedBox(
                                    width: constraints.maxWidth * .29,
                                    child: _roster(),
                                  ),
                                  Expanded(child: _details()),
                                ],
                              )
                      : _ledger(compact),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  void _back() {
    widget.audioService.playSfx(SfxId.uiClick);
    widget.onBack();
  }

  Widget _tabButton(String label, int index) => GestureDetector(
    onTap: () => setState(() => _tab = index),
    child: AnimatedContainer(
      duration: 180.ms,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: _tab == index ? const Color(0xff514120) : panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _tab == index ? gold : rim),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _tab == index ? gold : const Color(0xffe4dfd1),
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: rim),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: gold,
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
    ),
  );

  Widget _roster({bool horizontal = false}) => Container(
    margin: const EdgeInsets.all(10),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: panel,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: rim),
    ),
    child: ListView.builder(
      scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
      itemCount: monsters.length,
      itemBuilder: (_, index) {
        final monster = monsters[index];
        final locked = monster.isBoss && !widget.settingsStore.bossUnlocked;
        return GestureDetector(
          onTap: () => setState(() {
            _selected = index;
            _move = 0;
          }),
          child: Container(
            width: horizontal ? 190 : null,
            height: horizontal ? null : 72,
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: index == _selected ? gold : Colors.transparent,
                width: 2,
              ),
            ),
            child: Row(
              children: [
                if (locked)
                  const Icon(Icons.lock, color: Color(0xff617080), size: 34)
                else
                  _portrait(monster, 48),
                const SizedBox(width: 8),
                if (!locked) ElementBadge.element(monster.element, size: 27),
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        monster.isBoss
                            ? 'FINAL BOSS'
                            : monster.role.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: gold, fontSize: 9),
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

  Widget _details() {
    final monster = monsters[_selected];
    final locked = monster.isBoss && !widget.settingsStore.bossUnlocked;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 170,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: rim),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Center(
                    child: locked
                        ? const Icon(Icons.lock_outline, size: 80, color: ink)
                        : _portrait(monster, 132),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: locked ? _lockedDetails() : _identity(monster),
                ),
              ],
            ),
          ),
          if (!locked) ...[
            _stats(monster),
            _matchups(monster),
            _moves(monster),
          ],
        ],
      ),
    );
  }

  Widget _lockedDetails() => const Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedText(text: '???', fontSize: 34),
      SizedBox(height: 8),
      Text(
        'SEALED IN STORM SANCTUM',
        style: TextStyle(color: gold, fontWeight: FontWeight.bold),
      ),
      SizedBox(height: 7),
      Text(
        'Collect all 3 Sanctum Keys (Ember, Tide, Dawn) in Ladder Auctions '
        'and defeat the Final Boss on Stage 4 to unlock this entry.',
        style: TextStyle(color: Color(0xffe0dfdc), fontSize: 12),
      ),
    ],
  );

  Widget _identity(MonsterDef monster) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      OutlinedText(text: monster.name, fontSize: 30),
      const SizedBox(height: 5),
      Wrap(
        spacing: 6,
        children: [
          ElementBadge.element(monster.element, size: 28),
          _pill(monster.role.toUpperCase()),
          if (monster.permanentStunImmune) _pill('STUN IMMUNE'),
        ],
      ),
      const SizedBox(height: 5),
      Text(
        monster.flavorTitle,
        style: const TextStyle(color: gold, fontStyle: FontStyle.italic),
      ),
      const SizedBox(height: 5),
      Text(
        monster.bio,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xffe2e1df), fontSize: 12),
      ),
    ],
  );

  Widget _portrait(MonsterDef monster, double size) => SizedBox(
    width: size,
    height: size,
    child: Image.asset(
      monster.spritePath,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(monster.element.colorHex).withValues(alpha: .25),
          border: Border.all(color: Color(monster.element.colorHex), width: 3),
        ),
        child: Center(
          child: ElementBadge.element(monster.element, size: size * .48),
        ),
      ),
    ),
  );

  Widget _stats(MonsterDef monster) {
    final maxHp = monsters
        .where((entry) => !entry.isBoss || widget.settingsStore.bossUnlocked)
        .map((entry) => entry.hp)
        .fold<int>(420, (a, b) => a > b ? a : b);
    final stats = [
      ('HP', monster.hp, maxHp),
      ('ATK', monster.atk, 180),
      ('SPD', monster.spd, 150),
      ('STAM', monster.stam, 100),
    ];
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 8,
        children: stats.map((stat) {
          return SizedBox(
            width: 150,
            child: Row(
              children: [
                SizedBox(
                  width: 33,
                  child: Text(
                    stat.$1,
                    style: const TextStyle(color: gold, fontSize: 11),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: (stat.$2 / stat.$3).clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: ink,
                      valueColor: const AlwaysStoppedAnimation(gold),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '${stat.$2}',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _matchups(MonsterDef monster) {
    const elements = ElementType.values;
    final strong = elements
        .where(
          (element) =>
              widget.gameData.getElementMultiplier(monster.element, element) >=
              1.5,
        )
        .toList();
    final weak = elements
        .where(
          (element) =>
              widget.gameData.getElementMultiplier(element, monster.element) >=
              1.5,
        )
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 10,
        children: [
          _matchGroup('STRONG VS', strong),
          _matchGroup('WEAK TO', weak),
        ],
      ),
    );
  }

  Widget _matchGroup(String label, List<ElementType> elements) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '$label ',
        style: const TextStyle(
          color: gold,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
      if (elements.isEmpty)
        const Text('—', style: TextStyle(color: Colors.white))
      else
        ...elements.map(
          (element) => Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ElementBadge.element(element, size: 25, framed: true),
          ),
        ),
    ],
  );

  Widget _moves(MonsterDef monster) {
    final moves = widget.gameData.getMovesForMonster(monster);
    final selected = moves[_move.clamp(0, moves.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'MOVE KIT',
          style: TextStyle(color: gold, fontWeight: FontWeight.bold),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          children: [
            for (var index = 0; index < moves.length; index++)
              SizedBox(
                width: 112,
                child: SkillCard(
                  move: moves[index],
                  currentStamina: 100,
                  cooldownRemaining: 0,
                  isSelected: index == _move,
                  onTap: () => setState(() => _move = index),
                  minHeight: 78,
                ),
              ),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: rim),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      selected.name,
                      style: const TextStyle(
                        color: gold,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  ElementBadge.element(selected.element, size: 25),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      // ignore: lines_longer_than_80_chars
                      '${selected.powerMult}x • ${selected.staminaCost} STA • CD ${selected.cooldown}',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                _effects(selected),
                style: const TextStyle(color: Color(0xffdedbd0), fontSize: 11),
              ),
              Text(
                selected.description,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _effects(MoveDef move) => [
    if (move.statusChance > 0)
      // ignore: lines_longer_than_80_chars
      '${move.statusType?.name ?? 'status'} ${(move.statusChance * 100).round()}%',
    if (move.healPercent > 0) 'HEAL ${(move.healPercent * 100).round()}%',
    if (move.shieldPercent > 0) 'SHIELD ${(move.shieldPercent * 100).round()}%',
    if (move.staminaRestore > 0) '+${move.staminaRestore} stamina',
  ].join(' • ');

  Widget _ledger(bool compact) {
    final items = widget.gameData.itemsById.values.toList();
    final stats = [
      ('LADDER WINS', '${widget.settingsStore.ladderWins}', GameIconId.key),
      ('LOCAL PVP', '${widget.settingsStore.pvpPlayed}', GameIconId.gavel),
      (
        'HIGHEST BID',
        '${widget.settingsStore.highestBidPaid}G',
        GameIconId.coin,
      ),
      (
        'BESTIARIUM',
        '${widget.settingsStore.bossUnlocked ? 7 : 6}/7',
        GameIconId.key,
      ),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: stats
                .map(
                  (stat) => Container(
                    width: compact ? 145 : 190,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: panel,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: rim),
                    ),
                    child: Row(
                      children: [
                        ElementBadge.icon(stat.$3, size: 26),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stat.$1,
                              style: const TextStyle(color: gold, fontSize: 9),
                            ),
                            Text(
                              stat.$2,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: compact
              ? Column(
                  children: [
                    Expanded(child: _logs()),
                    Expanded(child: _items(items)),
                  ],
                )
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
        ? const Center(
            child: Text(
              'No auctions recorded yet. Win a Monster Draft or Sanctum '
              'Auction to fill your ledger!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xffd5d5d5)),
            ),
          )
        : ListView(
            children: [
              for (final row in widget.settingsStore.recentAuctionLogs.reversed)
                ListTile(
                  leading: ElementBadge.icon(GameIconId.gavel, size: 24),
                  title: Text(
                    row,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
            ],
          ),
  );

  Widget _items(List<ItemDef> items) => _ledgerPanel(
    'VAULT REFERENCE',
    ListView(
      children: [
        for (final kind in ItemKind.values) ...[
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              kind == ItemKind.sanctumKey
                  ? 'SANCTUM KEYS'
                  : kind == ItemKind.rune
                  ? 'TEAM RUNES'
                  : 'CONSUMABLES',
              style: const TextStyle(color: gold, fontWeight: FontWeight.bold),
            ),
          ),
          for (final item in items.where((item) => item.kind == kind))
            ListTile(
              leading: Image.asset(
                item.iconPath,
                width: 32,
                height: 32,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.stars, color: gold),
              ),
              title: Text(
                item.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                // ignore: lines_longer_than_80_chars
                '${item.statTag} • Opens: ${item.startBid}G\n${item.description}',
                style: const TextStyle(color: Color(0xffc9cbd2), fontSize: 10),
              ),
            ),
        ],
      ],
    ),
  );

  Widget _ledgerPanel(String title, Widget child) => Container(
    margin: const EdgeInsets.all(8),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: panel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: rim),
    ),
    child: Column(
      children: [
        Text(
          title,
          style: const TextStyle(color: gold, fontWeight: FontWeight.bold),
        ),
        Expanded(child: child),
      ],
    ),
  );
}
