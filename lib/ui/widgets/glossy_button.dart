import 'package:bid_to_brawl/core/theme.dart';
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
      AppPalette.ctaBlueTop,
      AppPalette.ctaBlueBot,
    ],
    this.lipColor,
    this.enabled = true,
    this.labelColor = AppPalette.textPrimary,
    this.borderRadius = 14,
    this.fontSize = 18,
    this.silent = false,
    this.onTapSound,
  });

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
    bool silent = false,
    VoidCallback? onTapSound,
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
    silent: silent,
    onTapSound: onTapSound,
    gradientColors: const [AppPalette.ctaGoldTop, AppPalette.ctaGoldBot],
    lipColor: AppPalette.ctaGoldLip,
  );

  factory GlossyButton.green({
    required String label,
    Key? key,
    VoidCallback? onPressed,
    Widget? leading,
    Widget? trailing,
    ValueChanged<bool>? onHover,
    VoidCallback? onDisabledTap,
    double minHeight = 48,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 22,
      vertical: 10,
    ),
    bool enabled = true,
    bool silent = false,
    VoidCallback? onTapSound,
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
    silent: silent,
    onTapSound: onTapSound,
    gradientColors: const [AppPalette.ctaGreenTop, AppPalette.ctaGreenBot],
    lipColor: AppPalette.ctaGreenLip,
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
    bool silent = false,
    VoidCallback? onTapSound,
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
    silent: silent,
    onTapSound: onTapSound,
    gradientColors: const [AppPalette.ctaRedTop, AppPalette.ctaRedBot],
    lipColor: AppPalette.ctaRedLip,
  );

  factory GlossyButton.steel({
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
    bool silent = false,
    VoidCallback? onTapSound,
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
    silent: silent,
    onTapSound: onTapSound,
    gradientColors: const [AppPalette.lockedTop, AppPalette.lockedBot],
    lipColor: AppPalette.lockedLip,
  );

  factory GlossyButton.charge({
    required String label,
    Key? key,
    VoidCallback? onPressed,
    ValueChanged<bool>? onHover,
    VoidCallback? onDisabledTap,
    double minHeight = 48,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 8,
    ),
    bool enabled = true,
    bool silent = false,
    VoidCallback? onTapSound,
  }) => GlossyButton(
    key: key,
    label: label,
    onPressed: onPressed,
    onHover: onHover,
    onDisabledTap: onDisabledTap,
    minHeight: minHeight,
    padding: padding,
    enabled: enabled,
    silent: silent,
    onTapSound: onTapSound,
    gradientColors: const [AppPalette.chargeTop, AppPalette.chargeBot],
    lipColor: AppPalette.chargeLip,
    fontSize: 15,
  );

  /// Wire once in app bootstrap so every GlossyButton and GlossyIconButton
  /// plays click, locked, and hover SFX automatically.
  static VoidCallback? defaultClickSfx;
  static VoidCallback? defaultLockedSfx;
  static ValueChanged<bool>? defaultHoverSfx;

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final Widget? trailing;
  final ValueChanged<bool>? onHover;
  final VoidCallback? onDisabledTap;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final List<Color> gradientColors;
  final Color? lipColor;
  final bool enabled;
  final Color labelColor;
  final double borderRadius;
  final double fontSize;
  final bool silent;
  final VoidCallback? onTapSound;

  @override
  State<GlossyButton> createState() => _GlossyButtonState();
}

class _GlossyButtonState extends State<GlossyButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.enabled && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final faceColors = _enabled
        ? widget.gradientColors
        : const [AppPalette.lockedTop, AppPalette.lockedBot];
    final lip = _enabled
        ? (widget.lipColor ??
              Color.lerp(faceColors.last, AppPalette.ink, 0.42)!)
        : AppPalette.lockedLip;
    final drop = _pressed && _enabled ? 2.5 : 0.0;
    final lipHeight = _pressed && _enabled ? 1.5 : 4.0;
    final scale = _hovered && _enabled && !_pressed ? 1.03 : 1.0;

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
        onTap: _handleTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 65),
            padding: EdgeInsets.only(top: drop, bottom: lipHeight),
            decoration: BoxDecoration(
              color: lip,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: AppPalette.ink, width: 2.6),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x99060A14),
                  offset: Offset(0, _pressed && _enabled ? 1 : 3.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.minHeight < 40.0 ? 40.0 : widget.minHeight,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    (widget.borderRadius - 2).clamp(4.0, 40.0),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: faceColors,
                  ),
                  border: Border.all(
                    color: _enabled
                        ? const Color(0x55FFFFFF)
                        : const Color(0x28FFFFFF),
                    width: 1.2,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 2,
                      left: 5,
                      right: 5,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x70FFFFFF), Color(0x14FFFFFF)],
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
                                fontSize: widget.fontSize,
                                strokeWidth: 2.8,
                                fillColor: _enabled
                                    ? widget.labelColor
                                    : AppPalette.textSecondary,
                                maxLines: 2,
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
      ),
    );
  }

  void _handleTap() {
    if (_enabled) {
      if (!widget.silent) {
        (widget.onTapSound ?? GlossyButton.defaultClickSfx)?.call();
      }
      widget.onPressed?.call();
    } else if (widget.onDisabledTap != null) {
      widget.onDisabledTap!();
    } else if (!widget.silent) {
      GlossyButton.defaultLockedSfx?.call();
    }
  }

  void _setHover(bool value) {
    if (_hovered == value) {
      return;
    }
    setState(() => _hovered = value);
    if (value && _enabled && !widget.silent) {
      GlossyButton.defaultHoverSfx?.call(true);
    }
    widget.onHover?.call(value);
  }

  void _setPressed(bool value) {
    if (!_enabled && value) {
      return;
    }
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
      AppPalette.ctaBlueTop,
      AppPalette.ctaBlueBot,
    ],
    this.lipColor,
    this.ringColor,
    this.silent = false,
    this.onTapSound,
  });

  /// Circular crimson X button framed in brushed steel, matching ML modals.
  factory GlossyIconButton.close({
    Key? key,
    required VoidCallback? onPressed,
    String tooltip = 'Close',
    double size = 42,
    bool silent = false,
  }) => GlossyIconButton(
    key: key,
    icon: const Icon(Icons.close_rounded, color: AppPalette.textPrimary),
    tooltip: tooltip,
    size: size,
    silent: silent,
    gradientColors: const [AppPalette.ctaRedTop, AppPalette.ctaRedBot],
    lipColor: AppPalette.ctaRedLip,
    ringColor: AppPalette.glassRim,
    onPressed: onPressed,
  );

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final ValueChanged<bool>? onHover;
  final VoidCallback? onDisabledTap;
  final double size;
  final bool enabled;
  final List<Color> gradientColors;
  final Color? lipColor;
  final Color? ringColor;
  final bool silent;
  final VoidCallback? onTapSound;

  @override
  State<GlossyIconButton> createState() => _GlossyIconButtonState();
}

class _GlossyIconButtonState extends State<GlossyIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.enabled && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final size = widget.size < 40.0 ? 40.0 : widget.size;
    final faceColors = _enabled
        ? widget.gradientColors
        : const [AppPalette.lockedTop, AppPalette.lockedBot];
    final lip = _enabled
        ? (widget.lipColor ??
              Color.lerp(faceColors.last, AppPalette.ink, 0.42)!)
        : AppPalette.lockedLip;

    final inner = Container(
      width: size,
      height: size,
      padding: EdgeInsets.only(bottom: _pressed && _enabled ? 1.0 : 3.0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: lip,
        border: Border.all(color: AppPalette.ink, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99060A14),
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: faceColors,
          ),
          border: Border.all(color: const Color(0x55FFFFFF)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 3,
              left: 7,
              right: 7,
              child: Container(
                height: size * 0.2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x70FFFFFF), Color(0x10FFFFFF)],
                  ),
                ),
              ),
            ),
            widget.icon,
          ],
        ),
      ),
    );

    final framed = widget.ringColor == null
        ? inner
        : Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.ringColor,
              border: Border.all(color: AppPalette.ink, width: 2),
            ),
            child: inner,
          );

    final btn = MouseRegion(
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
        onTap: _handleTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 90),
          scale: _pressed && _enabled
              ? 0.94
              : (_hovered && _enabled ? 1.05 : 1.0),
          child: framed,
        ),
      ),
    );
    return widget.tooltip == null
        ? btn
        : Tooltip(message: widget.tooltip, child: btn);
  }

  void _handleTap() {
    if (_enabled) {
      if (!widget.silent) {
        (widget.onTapSound ?? GlossyButton.defaultClickSfx)?.call();
      }
      widget.onPressed?.call();
    } else if (widget.onDisabledTap != null) {
      widget.onDisabledTap!();
    } else if (!widget.silent) {
      GlossyButton.defaultLockedSfx?.call();
    }
  }

  void _setHover(bool value) {
    if (_hovered == value) {
      return;
    }
    setState(() => _hovered = value);
    if (value && _enabled && !widget.silent) {
      GlossyButton.defaultHoverSfx?.call(true);
    }
    widget.onHover?.call(value);
  }

  void _setPressed(bool value) {
    if (!_enabled && value) {
      return;
    }
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }
}
