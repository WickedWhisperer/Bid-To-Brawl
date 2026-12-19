import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:material_ui/material_ui.dart';

class GlossyButton extends StatefulWidget {
  const GlossyButton({
    super.key,
    required this.label,
    this.onPressed,
    this.leading,
    this.trailing,
    this.onHover,
    this.onDisabledTap,
    this.minHeight = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    this.gradientColors = const [
      Color(colorPrimaryBlue),
      Color(colorPrimaryBlueDeep),
    ],
    this.enabled = true,
    this.labelColor = const Color(0xFFFFFFFF),
    this.borderRadius = 18,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final Widget? trailing;
  final ValueChanged<bool>? onHover;
  final VoidCallback? onDisabledTap;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final List<Color> gradientColors;
  final bool enabled;
  final Color labelColor;
  final double borderRadius;

  factory GlossyButton.gold({
    required String label,
    Key? key,
    VoidCallback? onPressed,
    Widget? leading,
    Widget? trailing,
    ValueChanged<bool>? onHover,
    VoidCallback? onDisabledTap,
    double minHeight = 48,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 10,
    ),
    bool enabled = true,
  }) => GlossyButton(
    key: key,
    label: label,
    onPressed: onPressed,
    leading: leading,
    trailing: trailing,
    onHover: onHover,
    onDisabledTap: onDisabledTap,
    minHeight: minHeight,
    padding: padding,
    enabled: enabled,
    gradientColors: const [Color(colorActiveGold), Color(colorActiveGoldDeep)],
    labelColor: const Color(colorInk),
  );

  factory GlossyButton.danger({
    required String label,
    Key? key,
    VoidCallback? onPressed,
    Widget? leading,
    Widget? trailing,
    ValueChanged<bool>? onHover,
    VoidCallback? onDisabledTap,
    double minHeight = 48,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 10,
    ),
    bool enabled = true,
  }) => GlossyButton(
    key: key,
    label: label,
    onPressed: onPressed,
    leading: leading,
    trailing: trailing,
    onHover: onHover,
    onDisabledTap: onDisabledTap,
    minHeight: minHeight,
    padding: padding,
    enabled: enabled,
    gradientColors: const [Color(colorDanger), Color(colorDangerDeep)],
  );

  factory GlossyButton.charge({
    required String label,
    Key? key,
    VoidCallback? onPressed,
    ValueChanged<bool>? onHover,
    VoidCallback? onDisabledTap,
    double minHeight = 48,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 10,
    ),
    bool enabled = true,
  }) => GlossyButton(
    key: key,
    label: label,
    onPressed: onPressed,
    onHover: onHover,
    onDisabledTap: onDisabledTap,
    minHeight: minHeight,
    padding: padding,
    enabled: enabled,
  );

  @override
  State<GlossyButton> createState() => _GlossyButtonState();
}

class _GlossyButtonState extends State<GlossyButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.enabled && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final colors = _enabled
        ? widget.gradientColors
        : const [Color(0xFF777B84), Color(0xFF454953)];
    final scale = _pressed ? 0.96 : (_hovered && _enabled ? 1.04 : 1.0);
    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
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
        onTap: _enabled ? widget.onPressed : widget.onDisabledTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 100),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: widget.minHeight < 44 ? 44 : widget.minHeight,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(color: const Color(colorInk), width: 3),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colors,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xA5000000),
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Color(colorGoldRim),
                    offset: Offset(0, 1),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 8,
                    right: 8,
                    top: 4,
                    child: IgnorePointer(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0x66FFFFFF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: widget.padding,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.leading != null) ...[
                          widget.leading!,
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: OutlinedText(
                              text: widget.label,
                              fontSize: 19,
                              strokeWidth: 2.5,
                              fillColor: widget.labelColor,
                              maxLines: 1,
                            ),
                          ),
                        ),
                        if (widget.trailing != null) ...[
                          const SizedBox(width: 8),
                          widget.trailing!,
                        ],
                      ],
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

class GlossyIconButton extends StatefulWidget {
  const GlossyIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.onHover,
    this.onDisabledTap,
    this.size = 44,
    this.enabled = true,
    this.gradientColors = const [
      Color(colorPrimaryBlue),
      Color(colorPrimaryBlueDeep),
    ],
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final ValueChanged<bool>? onHover;
  final VoidCallback? onDisabledTap;
  final double size;
  final bool enabled;
  final List<Color> gradientColors;

  @override
  State<GlossyIconButton> createState() => _GlossyIconButtonState();
}

class _GlossyIconButtonState extends State<GlossyIconButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool get _enabled => widget.enabled && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final size = widget.size < 40 ? 40.0 : widget.size;
    final icon = MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _hover(true),
      onExit: (_) => _hover(false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _enabled ? widget.onPressed : widget.onDisabledTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 100),
          scale: _pressed ? .96 : (_hovered && _enabled ? 1.04 : 1),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _enabled
                    ? widget.gradientColors
                    : const [Color(0xFF777B84), Color(0xFF454953)],
              ),
              border: Border.all(color: const Color(colorInk), width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x99000000),
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: Color(colorGoldRim),
                  offset: Offset(0, 1),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 4,
                  left: 7,
                  right: 7,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0x66FFFFFF),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                widget.icon,
              ],
            ),
          ),
        ),
      ),
    );
    return widget.tooltip == null
        ? icon
        : Tooltip(message: widget.tooltip, child: icon);
  }

  void _hover(bool value) {
    if (_hovered != value) {
      setState(() => _hovered = value);
      widget.onHover?.call(value);
    }
  }
}
