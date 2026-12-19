import 'dart:math' as math;

import 'package:bid_to_brawl/core/constants.dart';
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

  Color get _tint {
    if (monochromeColor != null) {
      return monochromeColor!;
    }
    final element = elementColors[iconId.name];
    if (element != null) {
      return Color(element);
    }
    return switch (iconId) {
      GameIconId.stun || GameIconId.stunImmune => const Color(0xFFFFD54F),
      GameIconId.burn || GameIconId.gavel => const Color(0xFFFF9800),
      GameIconId.shield || GameIconId.key => const Color(0xFF29B6F6),
      GameIconId.empower => const Color(0xFFAB47BC),
      GameIconId.coin => const Color(0xFFFFD54F),
      _ => const Color(0xFFFFFFFF),
    };
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = framed ? size * .70 : size;
    final path = iconId.assetPath;
    var glyph = path == null
        ? _fallbackIcon(iconSize)
        : SvgPicture.asset(
            path,
            width: iconSize,
            height: iconSize,
            colorFilter: monochromeColor == null
                ? null
                : ColorFilter.mode(monochromeColor!, BlendMode.srcIn),
            placeholderBuilder: (_) => _fallbackIcon(iconSize),
            errorBuilder: (_, __, ___) => _fallbackIcon(iconSize),
          );
    if (iconId == GameIconId.stunImmune) {
      glyph = Stack(
        alignment: Alignment.center,
        children: [
          glyph,
          CustomPaint(
            size: Size.square(iconSize),
            painter: _SlashPainter(_tint),
          ),
        ],
      );
    }
    final framedIcon = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [_discTint.withValues(alpha: .92), const Color(colorFrame)],
        ),
        border: Border.all(
          color: const Color(colorInk),
          width: mathMin(2, size * .055),
        ),
        boxShadow: const [
          BoxShadow(color: Color(colorGoldRim), blurRadius: 0, spreadRadius: 1),
        ],
      ),
      child: Center(child: glyph),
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
              framedIcon
            else
              SizedBox(
                width: size,
                height: size,
                child: Center(child: glyph),
              ),
            if (turnsLeft != null)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(colorInk),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(colorGoldRim),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: OutlinedText(
                      text: '$turnsLeft',
                      fontSize: 10,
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

  Color get _discTint => Color(elementColors[iconId.name] ?? colorFrame);

  Widget _fallbackIcon(double dimension) => CustomPaint(
    size: Size.square(dimension),
    painter: _GeometricIconPainter(iconId, monochromeColor ?? _tint),
  );
}

double mathMin(double a, double b) => a < b ? a : b;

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
      ..strokeWidth = size.shortestSide * .11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final center = Offset(size.width / 2, size.height / 2);
    final w = size.width;
    final h = size.height;
    final path = Path();
    switch (icon) {
      case GameIconId.fire || GameIconId.burn:
        path
          ..moveTo(center.dx, h * .08)
          ..cubicTo(w * .9, h * .45, w * .7, h * .52, center.dx, h * .92)
          ..cubicTo(w * .12, h * .8, w * .1, h * .52, center.dx, h * .08)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(center.dx, h * .68),
            width: w * .2,
            height: h * .3,
          ),
          Paint()..color = const Color(0xFFFFF4C2),
        );
      case GameIconId.water:
        path
          ..moveTo(center.dx, h * .08)
          ..cubicTo(w * .35, h * .44, w * .16, h * .56, w * .22, h * .7)
          ..cubicTo(w * .3, h * .98, w * .72, h * .98, w * .8, h * .7)
          ..cubicTo(w * .84, h * .54, w * .64, h * .35, center.dx, h * .08)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.nature:
        path
          ..moveTo(w * .15, h * .82)
          ..cubicTo(w * .12, h * .25, w * .5, h * .05, w * .88, h * .13)
          ..cubicTo(w * .92, h * .63, w * .68, h * .93, w * .15, h * .82)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawLine(
          Offset(w * .2, h * .8),
          Offset(w * .75, h * .23),
          stroke,
        );
      case GameIconId.light:
        final points = <Offset>[];
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? w * .46 : w * .20;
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
        canvas.drawCircle(center, w * .39, paint);
        canvas.drawCircle(
          Offset(w * .66, h * .35),
          w * .34,
          Paint()..color = const Color(colorFrame),
        );
      case GameIconId.stun:
        path
          ..moveTo(w * .6, h * .04)
          ..lineTo(w * .22, h * .55)
          ..lineTo(w * .48, h * .55)
          ..lineTo(w * .35, h * .96)
          ..lineTo(w * .8, h * .4)
          ..lineTo(w * .54, h * .4)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.shield || GameIconId.stunImmune:
        path
          ..moveTo(w * .5, h * .06)
          ..lineTo(w * .9, h * .22)
          ..lineTo(w * .83, h * .65)
          ..quadraticBezierTo(w * .75, h * .84, w * .5, h * .96)
          ..quadraticBezierTo(w * .22, h * .82, w * .17, h * .65)
          ..lineTo(w * .1, h * .22)
          ..close();
        canvas.drawPath(path, paint);
      case GameIconId.empower:
        canvas.drawLine(Offset(w * .5, h * .9), Offset(w * .5, h * .2), stroke);
        path
          ..moveTo(w * .18, h * .46)
          ..lineTo(w * .5, h * .13)
          ..lineTo(w * .82, h * .46)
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
              width: w * .28,
              height: h * .62,
            ),
            Radius.circular(w * .07),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -h * .32),
              width: w * .62,
              height: h * .22,
            ),
            Radius.circular(w * .06),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, h * .32),
              width: w * .62,
              height: h * .22,
            ),
            Radius.circular(w * .06),
          ),
          paint,
        );
        canvas.restore();
      case GameIconId.key:
        canvas.drawCircle(Offset(w * .35, h * .34), w * .19, stroke);
        canvas.drawLine(
          Offset(w * .49, h * .48),
          Offset(w * .82, h * .82),
          stroke,
        );
        canvas.drawLine(
          Offset(w * .67, h * .66),
          Offset(w * .83, h * .54),
          stroke,
        );
      case GameIconId.coin:
        canvas.drawCircle(center, w * .42, stroke);
        canvas.drawCircle(center, w * .31, stroke);
        final star = Path()
          ..moveTo(center.dx, h * .26)
          ..lineTo(w * .56, h * .42)
          ..lineTo(w * .73, h * .43)
          ..lineTo(w * .6, h * .55)
          ..lineTo(w * .65, h * .73)
          ..lineTo(center.dx, h * .63)
          ..lineTo(w * .35, h * .73)
          ..lineTo(w * .4, h * .55)
          ..lineTo(w * .27, h * .43)
          ..lineTo(w * .44, h * .42)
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
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.shortestSide * .12
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * .27, size.height * .77),
      Offset(size.width * .75, size.height * .27),
      paint,
    );
    final edge = Paint()
      ..color = const Color(colorInk)
      ..strokeWidth = size.shortestSide * .2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * .27, size.height * .77),
      Offset(size.width * .75, size.height * .27),
      edge,
    );
    canvas.drawLine(
      Offset(size.width * .27, size.height * .77),
      Offset(size.width * .75, size.height * .27),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SlashPainter oldDelegate) =>
      oldDelegate.color != color;
}
