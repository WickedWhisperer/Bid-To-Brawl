import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:flutter/widgets.dart';

/// Bold, ink-outlined display text for game headers and combat feedback.
class OutlinedText extends StatelessWidget {
  const OutlinedText({
    super.key,
    required this.text,
    required this.fontSize,
    this.fillColor = const Color(0xFFFFFFFF),
    this.strokeColor = const Color(colorInk),
    this.strokeWidth = 3.5,
    this.fontWeight,
    this.textAlign = TextAlign.center,
    this.maxLines,
    this.overflow = TextOverflow.ellipsis,
    this.letterSpacing = 0.3,
    this.shadowOffset = const Offset(0, 2),
  });

  final String text;
  final double fontSize;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;
  final FontWeight? fontWeight;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow overflow;
  final double letterSpacing;
  final Offset? shadowOffset;

  @override
  Widget build(BuildContext context) {
    final baseStyle = gameTextStyles.display.copyWith(
      fontSize: fontSize,
      fontWeight: fontWeight ?? FontWeight.w400,
      letterSpacing: letterSpacing,
      height: 1.06,
      decoration: TextDecoration.none,
    );
    final shadow = shadowOffset == null
        ? null
        : [Shadow(color: strokeColor, offset: shadowOffset!, blurRadius: 0)];
    return Stack(
      children: [
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..strokeCap = StrokeCap.round
              ..color = strokeColor,
            shadows: shadow,
          ),
        ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          style: baseStyle.copyWith(color: fillColor),
        ),
      ],
    );
  }
}
