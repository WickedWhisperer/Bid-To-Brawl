import 'dart:math' as math;

import 'package:bid_to_brawl/core/theme.dart';
import 'package:bid_to_brawl/data/models/element_type.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum GameIconId {
  fire,
  water,
  nature,
  light,
  dark,
  stun,
  burn,
  shield,
  empower,
  gavel,
  key,
  coin,
  stunImmune,
}

extension GameIconAsset on GameIconId {
  String? get assetPath =>
      this == GameIconId.stunImmune ? null : 'assets/images/icons/$name.svg';
}

class ElementBadge extends StatelessWidget {
  const ElementBadge._({
    super.key,
    required this.iconId,
    this.size = 32,
    this.framed = false,
    this.monochromeColor,
    this.turnsLeft,
    this.semanticsLabel,
  });

  factory ElementBadge.element(
    ElementType element, {
    Key? key,
    double size = 32,
    bool framed = false,
    Color? monochromeColor,
  }) => ElementBadge._(
    key: key,
    iconId: GameIconId.values.byName(element.name),
    size: size,
    framed: framed,
    monochromeColor: monochromeColor,
    semanticsLabel: '${element.label} element',
  );

  factory ElementBadge.status(
    StatusType status, {
    Key? key,
    double size = 32,
    bool framed = false,
    int? turnsLeft,
    Color? monochromeColor,
  }) => ElementBadge._(
    key: key,
    iconId: GameIconId.values.byName(status.name),
    size: size,
    framed: framed,
    turnsLeft: turnsLeft,
    monochromeColor: monochromeColor,
    semanticsLabel: '${status.name} status',
  );

  factory ElementBadge.icon(
    GameIconId iconId, {
    Key? key,
    double size = 32,
    bool framed = false,
    int? turnsLeft,
    Color? monochromeColor,
  }) => ElementBadge._(
    key: key,
    iconId: iconId,
    size: size,
    framed: framed,
    turnsLeft: turnsLeft,
    monochromeColor: monochromeColor,
    semanticsLabel: iconId.name,
  );

  factory ElementBadge.stunImmune({
    Key? key,
    double size = 32,
    bool framed = false,
    int? turnsLeft,
  }) => ElementBadge._(
    key: key,
    iconId: GameIconId.stunImmune,
    size: size,
    framed: framed,
    turnsLeft: turnsLeft,
    semanticsLabel: 'Stun immunity',
  );

  final GameIconId iconId;
  final double size;
  final bool framed;
  final Color? monochromeColor;
  final int? turnsLeft;
  final String? semanticsLabel;

  (Color top, Color bot, Color rim) get _tilePalette => switch (iconId) {
    GameIconId.fire || GameIconId.burn => (
      const Color(0xFFF2432F),
      const Color(0xFF9E140B),
      const Color(0xFFFF9A66),
    ),
    GameIconId.water => (
      const Color(0xFF2BA6F7),
      const Color(0xFF0B56A8),
      const Color(0xFF8DE2FF),
    ),
    GameIconId.nature => (
      const Color(0xFF5BBF38),
      const Color(0xFF226E16),
      const Color(0xFFA9F06E),
    ),
    GameIconId.light => (
      const Color(0xFFEDE3C2),
      const Color(0xFFB5A06B),
      const Color(0xFFFFFFFF),
    ),
    GameIconId.dark => (
      const Color(0xFF4E4959),
      const Color(0xFF1E1A26),
      const Color(0xFFA89BBF),
    ),
    GameIconId.stun || GameIconId.stunImmune => (
      const Color(0xFFFFE156),
      const Color(0xFFC98000),
      const Color(0xFFFFF3A6),
    ),
    GameIconId.shield || GameIconId.key => (
      const Color(0xFF4BC1FF),
      const Color(0xFF0F68AC),
      const Color(0xFFB5ECFF),
    ),
    GameIconId.empower => (
      const Color(0xFFBA68C8),
      const Color(0xFF6A1B9A),
      const Color(0xFFE1BEE7),
    ),
    GameIconId.coin || GameIconId.gavel => (
      const Color(0xFFFFD85E),
      const Color(0xFFC97800),
      const Color(0xFFFFF2B8),
    ),
  };

  Color get _tint => monochromeColor ?? _tilePalette.$1;

  @override
  Widget build(BuildContext context) {
    final iconSize = framed ? size * 0.68 : size;
    final path = iconId.assetPath;
    final effectiveColor = framed && monochromeColor == null
        ? AppPalette.textPrimary
        : monochromeColor;
    var glyph = path == null
        ? _fallbackIcon(iconSize, effectiveColor)
        : SvgPicture.asset(
            path,
            width: iconSize,
            height: iconSize,
            colorFilter: effectiveColor == null
                ? null
                : ColorFilter.mode(effectiveColor, BlendMode.srcIn),
            placeholderBuilder: (_) => _fallbackIcon(iconSize, effectiveColor),
            errorBuilder: (context, error, stack) =>
                _fallbackIcon(iconSize, effectiveColor),
          );
    if (iconId == GameIconId.stunImmune) {
      glyph = Stack(
        alignment: Alignment.center,
        children: [
          glyph,
          CustomPaint(
            size: Size.square(iconSize),
            painter: _SlashPainter(AppPalette.goldBright),
          ),
        ],
      );
    }

    final (top, bot, rim) = _tilePalette;
    final radius = (size * 0.24).clamp(4.0, 10.0);
    final borderW = math.min(2.0, math.max(1.2, size * 0.065));

    final framedTile = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bot],
        ),
        border: Border.all(color: AppPalette.ink, width: borderW),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88060A14),
            offset: Offset(0, 1.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(math.max(2.0, radius - borderW)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(
              color: rim.withValues(alpha: 0.72),
              width: 1.0,
            ),
            borderRadius: BorderRadius.circular(
              math.max(2.0, radius - borderW),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 1.5,
                left: 3,
                right: 3,
                child: Container(
                  height: math.max(2.0, size * 0.16),
                  decoration: BoxDecoration(
                    color: const Color(0x45FFFFFF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              glyph,
            ],
          ),
        ),
      ),
    );

    return Semantics(
      label: semanticsLabel,
      image: true,
      child: SizedBox(
        width: framed ? size : size + (turnsLeft == null ? 0 : 7),
        height: framed ? size : size + (turnsLeft == null ? 0 : 7),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (framed)
              framedTile
            else
              SizedBox(
                width: size,
                height: size,
                child: Center(child: glyph),
              ),
            if (turnsLeft != null)
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 15,
                    minHeight: 15,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3.5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.ink,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: AppPalette.gold, width: 1.1),
                  ),
                  child: Center(
                    child: OutlinedText(
                      text: '$turnsLeft',
                      fontSize: 9.5,
                      strokeWidth: 1,
                      shadowOffset: null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackIcon(double dimension, Color? overrideColor) => CustomPaint(
    size: Size.square(dimension),
    painter: _GeometricIconPainter(iconId, overrideColor ?? _tint),
  );
}

class _GeometricIconPainter extends CustomPainter {
  const _GeometricIconPainter(this.icon, this.color);
  final GameIconId icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final center = Offset(size.width / 2, size.height / 2);
    final w = size.width;
    final h = size.height;
    final path = Path();
    switch (icon) {
      case GameIconId.fire || GameIconId.burn:
        path
          ..moveTo(center.dx, h * 0.08)
          ..cubicTo(w * 0.9, h * 0.45, w * 0.7, h * 0.52, center.dx, h * 0.92)
          ..cubicTo(w * 0.12, h * 0.8, w * 0.1, h * 0.52, center.dx, h * 0.08)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(center.dx, h * 0.68),
            width: w * 0.2,
            height: h * 0.3,
          ),
          Paint()..color = const Color(0xFFFFF4C2),
        );
      case GameIconId.water:
        path
          ..moveTo(center.dx, h * 0.08)
          ..cubicTo(w * 0.35, h * 0.44, w * 0.16, h * 0.56, w * 0.22, h * 0.7)
          ..cubicTo(w * 0.3, h * 0.98, w * 0.72, h * 0.98, w * 0.8, h * 0.7)
          ..cubicTo(w * 0.84, h * 0.54, w * 0.64, h * 0.35, center.dx, h * 0.08)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.nature:
        path
          ..moveTo(w * 0.15, h * 0.82)
          ..cubicTo(w * 0.12, h * 0.25, w * 0.5, h * 0.05, w * 0.88, h * 0.13)
          ..cubicTo(w * 0.92, h * 0.63, w * 0.68, h * 0.93, w * 0.15, h * 0.82)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawLine(
          Offset(w * 0.2, h * 0.8),
          Offset(w * 0.75, h * 0.23),
          stroke,
        );
      case GameIconId.light:
        final points = <Offset>[];
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? w * 0.46 : w * 0.20;
          final angle = -math.pi / 2 + i * math.pi / 5;
          points.add(
            Offset(
              center.dx + radius * math.cos(angle),
              center.dy + radius * math.sin(angle),
            ),
          );
        }
        path.moveTo(points.first.dx, points.first.dy);
        for (final p in points.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        path.close();
        canvas.drawPath(path, paint);
      case GameIconId.dark:
        canvas.drawCircle(center, w * 0.39, paint);
        canvas.drawCircle(
          Offset(w * 0.66, h * 0.35),
          w * 0.34,
          Paint()..color = AppPalette.ink,
        );
      case GameIconId.stun:
        path
          ..moveTo(w * 0.6, h * 0.04)
          ..lineTo(w * 0.22, h * 0.55)
          ..lineTo(w * 0.48, h * 0.55)
          ..lineTo(w * 0.35, h * 0.96)
          ..lineTo(w * 0.8, h * 0.4)
          ..lineTo(w * 0.54, h * 0.4)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.shield || GameIconId.stunImmune:
        path
          ..moveTo(w * 0.5, h * 0.06)
          ..lineTo(w * 0.9, h * 0.22)
          ..lineTo(w * 0.83, h * 0.65)
          ..quadraticBezierTo(w * 0.75, h * 0.84, w * 0.5, h * 0.96)
          ..quadraticBezierTo(w * 0.22, h * 0.82, w * 0.17, h * 0.65)
          ..lineTo(w * 0.1, h * 0.22)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.empower:
        canvas.drawLine(
          Offset(w * 0.5, h * 0.9),
          Offset(w * 0.5, h * 0.2),
          stroke,
        );
        path
          ..moveTo(w * 0.18, h * 0.46)
          ..lineTo(w * 0.5, h * 0.13)
          ..lineTo(w * 0.82, h * 0.46)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.gavel:
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: w * 0.28,
              height: h * 0.62,
            ),
            Radius.circular(w * 0.07),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -h * 0.32),
              width: w * 0.62,
              height: h * 0.22,
            ),
            Radius.circular(w * 0.06),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, h * 0.32),
              width: w * 0.62,
              height: h * 0.22,
            ),
            Radius.circular(w * 0.06),
          ),
          paint,
        );
        canvas.restore();
      case GameIconId.key:
        canvas.drawCircle(Offset(w * 0.35, h * 0.34), w * 0.19, stroke);
        canvas.drawLine(
          Offset(w * 0.49, h * 0.48),
          Offset(w * 0.82, h * 0.82),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.67, h * 0.66),
          Offset(w * 0.83, h * 0.54),
          stroke,
        );
      case GameIconId.coin:
        canvas.drawCircle(center, w * 0.42, stroke);
        canvas.drawCircle(center, w * 0.31, stroke);
        final star = Path()
          ..moveTo(center.dx, h * 0.26)
          ..lineTo(w * 0.56, h * 0.42)
          ..lineTo(w * 0.73, h * 0.43)
          ..lineTo(w * 0.6, h * 0.55)
          ..lineTo(w * 0.65, h * 0.73)
          ..lineTo(center.dx, h * 0.63)
          ..lineTo(w * 0.35, h * 0.73)
          ..lineTo(w * 0.4, h * 0.55)
          ..lineTo(w * 0.27, h * 0.43)
          ..lineTo(w * 0.44, h * 0.42)
          ..close();
        canvas.drawPath(star, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GeometricIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color;
}

class _SlashPainter extends CustomPainter {
  const _SlashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width * 0.27, size.height * 0.77);
    final end = Offset(size.width * 0.75, size.height * 0.27);
    final edge = Paint()
      ..color = AppPalette.ink
      ..strokeWidth = size.shortestSide * 0.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final fill = Paint()
      ..color = color
      ..strokeWidth = size.shortestSide * 0.12
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(start, end, edge);
    canvas.drawLine(start, end, fill);
  }

  @override
  bool shouldRepaint(covariant _SlashPainter oldDelegate) =>
      oldDelegate.color != color;
}
