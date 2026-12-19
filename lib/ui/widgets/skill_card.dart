import 'package:bid_to_brawl/core/constants.dart';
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
  Widget build(BuildContext context) {
    final colors = _elementGradient(widget.move.element);
    final rim = widget.isSelected
        ? const Color(colorActiveGold)
        : const Color(0xFFE7E8E9);
    final cardHeight = widget.minHeight < 72 ? 72.0 : widget.minHeight;
    return MouseRegion(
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
          scale: _pressed ? .96 : (_hovered && !_unusable ? 1.04 : 1),
          child: SizedBox(
            width: widget.width,
            height: cardHeight,
            child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(colorInk), width: 3),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colors,
                ),
                boxShadow: [
                  const BoxShadow(
                    color: Color(0xB8000000),
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: rim,
                    offset: const Offset(0, 1),
                    blurRadius: widget.isSelected ? 9 : 0,
                    spreadRadius: widget.isSelected ? 1 : 0,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(5, 4, 5, 2),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _targetMarker(widget.move.targetType),
                                    _staminaChip(),
                                  ],
                                ),
                                const Spacer(),
                                ElementBadge.element(
                                  widget.move.element,
                                  size: 25,
                                  framed: true,
                                ),
                                const Spacer(),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: OutlinedText(
                                    text: widget.move.name,
                                    fontSize: 14,
                                    strokeWidth: 2.3,
                                    maxLines: 1,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                _effectTag(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      left: 8,
                      right: 8,
                      top: 4,
                      child: IgnorePointer(
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            color: const Color(0x70FFFFFF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    if (_unusable)
                      Positioned.fill(
                        child: Container(
                          color: _coolingDown
                              ? const Color(0xB80E1320)
                              : const Color(0xA8B71C1C),
                          alignment: Alignment.center,
                          child: OutlinedText(
                            text: _coolingDown
                                ? 'CD: ${widget.cooldownRemaining}'
                                : (_lowStamina ? 'LOW STAM' : 'LOCKED'),
                            fontSize: 18,
                            strokeWidth: 3,
                            maxLines: 1,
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
    );
  }

  Widget _staminaChip() {
    final low = _lowStamina;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: low
            ? const Color(colorDanger)
            : const Color(colorInk).withValues(alpha: .82),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xBFFFFFFF), width: .8),
      ),
      child: Text(
        '${widget.move.staminaCost}',
        style: gameTextStyles.display.copyWith(
          color: const Color(0xFFFFFFFF),
          fontSize: 11,
          height: 1,
        ),
      ),
    );
  }

  Widget _effectTag() => Container(
    constraints: const BoxConstraints(maxWidth: 140),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      color: const Color(colorInk).withValues(alpha: .77),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      _effectLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gameTextStyles.body.copyWith(
        color: const Color(0xFFFFFFFF),
        fontSize: 8,
        height: 1.1,
        fontWeight: FontWeight.w900,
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
        width: 4,
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: const BoxDecoration(
          color: Color(0xFFFFFFFF),
          shape: BoxShape.circle,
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
            color: Color(0xFFFFFFFF),
            fontSize: 10,
            height: 1,
            fontWeight: FontWeight.w900,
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
      border: Border.all(color: const Color(0xFFFFFFFF), width: 1.5),
    ),
    child: Center(
      child: Container(
        width: 3,
        height: 3,
        decoration: const BoxDecoration(
          color: Color(0xFFFFFFFF),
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
  ElementType.fire => const [Color(0xFFFF8F00), Color(0xFFE65100)],
  ElementType.water => const [Color(0xFF29B6F6), Color(0xFF0277BD)],
  ElementType.nature => const [Color(0xFF66BB6A), Color(0xFF2E7D32)],
  ElementType.light => const [Color(0xFFFDD835), Color(0xFFD48806)],
  ElementType.dark => const [Color(0xFFAB47BC), Color(0xFF4A148C)],
};
