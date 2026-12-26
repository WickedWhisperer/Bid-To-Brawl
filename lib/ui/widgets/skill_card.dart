import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/widgets.dart';

class SkillCard extends StatefulWidget {
  const SkillCard({
    super.key,
    required this.move,
    required this.currentStamina,
    required this.cooldownRemaining,
    this.isSelected = false,
    this.isSpecial = false,
    this.lockedLabel,
    this.isDisabled = false,
    this.onTap,
    this.onDisabledTap,
    this.onHover,
    this.width,
    this.minHeight = 76,
  });

  final MoveDef move;
  final int currentStamina;
  final int cooldownRemaining;
  final bool isSelected;
  final bool isSpecial;

  /// Overrides the text shown over a disabled card.
  final String? lockedLabel;
  final bool isDisabled;
  final VoidCallback? onTap;
  final VoidCallback? onDisabledTap;
  final ValueChanged<bool>? onHover;
  final double? width;
  final double minHeight;

  @override
  State<SkillCard> createState() => _SkillCardState();
}

class _SkillCardState extends State<SkillCard> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _coolingDown => widget.cooldownRemaining > 0;
  bool get _lowStamina => widget.currentStamina < widget.move.staminaCost;
  bool get _unusable => widget.isDisabled || _coolingDown || _lowStamina;

  @override
  void didUpdateWidget(covariant SkillCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_unusable && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.isSpecial
        ? const [Color(0xFF9C55D6), Color(0xFF40205F)]
        : _elementGradient(widget.move.element);
    final cardHeight = widget.minHeight.clamp(52.0, 120.0);
    final compact = cardHeight <= 66;
    final borderWidth = compact ? 2.4 : 3.0;
    final borderColor = widget.isSelected || widget.isSpecial
        ? AppPalette.goldBright
        : AppPalette.ink;
    final rimColor = widget.isSelected
        ? AppPalette.goldBright
        : const Color(0xCCFFFFFF);
    final innerRadius = 13.0 - borderWidth;

    return Semantics(
      button: true,
      enabled: !_unusable,
      child: MouseRegion(
        cursor: _unusable ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => _setHover(true),
        onExit: (_) {
          _setHover(false);
          _setPressed(false);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: _unusable ? widget.onDisabledTap : widget.onTap,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 100),
            scale: _pressed && !_unusable
                ? 0.96
                : (_hovered && !_unusable ? 1.04 : 1.0),
            child: SizedBox(
              width: widget.width,
              height: cardHeight,
              child: Container(
                margin: EdgeInsets.only(
                  top: _pressed && !_unusable ? 2.0 : 0.0,
                  bottom: compact ? 2.5 : 4.0,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: borderColor, width: borderWidth),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: colors,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.ink,
                      offset: Offset(0, _pressed && !_unusable ? 1.5 : 3.5),
                      blurRadius: 0,
                    ),
                    if (widget.isSelected)
                      BoxShadow(
                        color: rimColor.withValues(alpha: 0.7),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(innerRadius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        left: 6,
                        right: 6,
                        top: 2,
                        child: IgnorePointer(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x70FFFFFF),
                                  Color(0x14FFFFFF),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: compact
                            ? const EdgeInsets.fromLTRB(3, 1, 3, 1)
                            : const EdgeInsets.fromLTRB(5, 4, 5, 3),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _targetMarker(widget.move.targetType),
                                _staminaChip(compact),
                              ],
                            ),
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: ElementBadge.element(
                                    widget.move.element,
                                    size: compact ? 19 : 28,
                                    framed: true,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              height: compact ? 11 : 16,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: OutlinedText(
                                  text: widget.isSpecial
                                      ? '\u2605 ${widget.move.name}'
                                      : widget.move.name,
                                  fontSize: compact ? 10.5 : 14,
                                  strokeWidth: 2.4,
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 0 : 2),
                            _effectTag(compact),
                          ],
                        ),
                      ),
                      if (_unusable)
                        Positioned.fill(
                          child: Container(
                            color: _overlayColor,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: OutlinedText(
                                text: _unusableLabel,
                                fontSize: 18,
                                strokeWidth: 3,
                                fillColor: _coolingDown
                                    ? AppPalette.goldBright
                                    : AppPalette.textPrimary,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color get _overlayColor {
    if (_coolingDown) {
      return const Color(0xC80A1620);
    }
    if (_lowStamina) {
      return const Color(0xB8690B09);
    }
    return const Color(0xB00A1620);
  }

  String get _unusableLabel {
    if (_coolingDown) {
      return 'CD: ${widget.cooldownRemaining}';
    }
    if (_lowStamina) {
      return 'LOW STAM';
    }
    return widget.lockedLabel ?? 'LOCKED';
  }

  Widget _staminaChip(bool compact) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 4.5 : 5,
      vertical: 1,
    ),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _lowStamina
            ? const [AppPalette.ctaRedTop, AppPalette.ctaRedBot]
            : const [AppPalette.stamina, AppPalette.ctaBlueBot],
      ),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppPalette.ink, width: 1.2),
    ),
    child: Text(
      '${widget.move.staminaCost}',
      style: gameTextStyles.display.copyWith(
        color: AppPalette.textPrimary,
        fontSize: compact ? 10 : 11,
        height: 1,
        decoration: TextDecoration.none,
      ),
    ),
  );

  Widget _effectTag(bool compact) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      color: AppPalette.headerTealBot.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: AppPalette.ink, width: 0.9),
    ),
    child: Text(
      _effectLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gameTextStyles.body.copyWith(
        color: AppPalette.textPrimary,
        fontSize: compact ? 7.2 : 8.5,
        height: 1.05,
        fontWeight: FontWeight.w900,
        decoration: TextDecoration.none,
      ),
    ),
  );

  String get _effectLabel {
    final move = widget.move;
    if (move.statusType == StatusType.stun) {
      return '${_chancePrefix}STUN';
    }
    if (move.statusType == StatusType.burn) {
      return move.statusChance < 1
          ? '$_chancePercent BURN'
          : 'BURN ${move.statusDuration}T';
    }
    if (move.shieldPercent > 0) {
      return 'SHIELD ${(move.shieldPercent * 100).round()}%';
    }
    if (move.healPercent > 0 && move.staminaRestore > 0) {
      return 'HEAL +STAM';
    }
    if (move.healPercent > 0) {
      return 'HEAL ${(move.healPercent * 100).round()}%';
    }
    if (move.staminaRestore > 0) {
      return '+${move.staminaRestore} STAM';
    }
    if (move.statusType == StatusType.empower) {
      return 'EMP ${move.statusDuration}T';
    }
    if (move.powerMult > 0) {
      final digits = move.powerMult * 10 % 1 == 0 ? 1 : 2;
      return '${move.powerMult.toStringAsFixed(digits)}x DMG';
    }
    return 'SUPPORT';
  }

  String get _chancePercent => '${(widget.move.statusChance * 100).round()}%';
  String get _chancePrefix =>
      widget.move.statusChance < 1 ? '$_chancePercent ' : '';

  Widget _targetMarker(TargetType target) {
    final label = switch (target) {
      TargetType.singleEnemy => 'Single enemy',
      TargetType.allEnemies => 'All enemies',
      TargetType.singleAlly => 'Single ally',
      TargetType.allAllies => 'All allies',
      TargetType.self => 'Self',
    };
    final marker = switch (target) {
      TargetType.singleEnemy => _dotMarker(1),
      TargetType.allEnemies => _dotMarker(3),
      TargetType.singleAlly => _plusMarker(1),
      TargetType.allAllies => _plusMarker(3),
      TargetType.self => _selfMarker(),
    };
    return Semantics(label: label, child: marker);
  }

  Widget _dotMarker(int count) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      count,
      (_) => Container(
        width: 4.5,
        height: 4.5,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: AppPalette.textPrimary,
          shape: BoxShape.circle,
          border: Border.all(color: AppPalette.ink, width: 0.7),
        ),
      ),
    ),
  );

  Widget _plusMarker(int count) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      count,
      (_) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          '+',
          style: TextStyle(
            color: AppPalette.textPrimary,
            fontSize: 10,
            height: 1,
            fontWeight: FontWeight.w900,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    ),
  );

  Widget _selfMarker() => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppPalette.textPrimary, width: 1.5),
    ),
    child: Center(
      child: Container(
        width: 3,
        height: 3,
        decoration: const BoxDecoration(
          color: AppPalette.textPrimary,
          shape: BoxShape.circle,
        ),
      ),
    ),
  );

  void _setHover(bool value) {
    if (_hovered == value) {
      return;
    }
    setState(() => _hovered = value);
    widget.onHover?.call(value);
  }

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }
}

List<Color> _elementGradient(ElementType element) => switch (element) {
  ElementType.fire => const [AppPalette.elFire, Color(0xFF9E140B)],
  ElementType.water => const [AppPalette.elWater, Color(0xFF0B56A8)],
  ElementType.nature => const [AppPalette.elNature, Color(0xFF226E16)],
  ElementType.light => const [AppPalette.elLight, Color(0xFFB5A06B)],
  ElementType.dark => const [AppPalette.elDark, Color(0xFF1E1A26)],
};
