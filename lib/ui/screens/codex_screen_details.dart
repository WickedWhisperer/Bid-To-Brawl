part of 'codex_screen.dart';

extension _CodexMonsterDetailsPresentation on _CodexScreenState {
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
}
