part of 'codex_screen.dart';

extension _CodexLedgerPresentation on _CodexScreenState {
  Widget _ledger(bool compact) {
    final items = widget.gameData.itemsById.values.toList();
    final discovered = _discoveredMonsters;
    final total = _totalMonsters;
    final stats = [
      ('LADDER WINS', '${widget.settingsStore.ladderWins}', GameIconId.key),
      ('LOCAL PVP', '${widget.settingsStore.pvpPlayed}', GameIconId.gavel),
      (
        'HIGHEST BID',
        '${widget.settingsStore.highestBidPaid}G',
        GameIconId.coin,
      ),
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
