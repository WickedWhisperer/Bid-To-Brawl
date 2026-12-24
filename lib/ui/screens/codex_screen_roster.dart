part of 'codex_screen.dart';

extension _CodexRosterPresentation on _CodexScreenState {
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
}
