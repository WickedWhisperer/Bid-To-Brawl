import 'dart:math' as math;

import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/ui/widgets/element_badge.dart';
import 'package:bid_to_brawl/ui/widgets/outlined_text.dart';
import 'package:flutter/widgets.dart';

class GavelTimer extends StatefulWidget {
  const GavelTimer({
    super.key,
    required this.remainingSeconds,
    this.totalSeconds = 10,
    this.isActive = true,
    this.isPaused = false,
    this.size = 64,
  });

  final int remainingSeconds;
  final int totalSeconds;
  final bool isActive;
  final bool isPaused;
  final double size;

  @override
  State<GavelTimer> createState() => _GavelTimerState();
}

class _GavelTimerState extends State<GavelTimer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  bool get _urgent =>
      widget.isActive && !widget.isPaused && widget.remainingSeconds <= 3;

  @override
  void initState() {
    super.initState();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant GavelTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive ||
        oldWidget.isPaused != widget.isPaused ||
        (oldWidget.remainingSeconds <= 3) != (widget.remainingSeconds <= 3)) {
      _syncPulse();
    }
  }

  void _syncPulse() {
    if (_urgent) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = widget.remainingSeconds < 0 ? 0 : widget.remainingSeconds;
    final progress = widget.totalSeconds <= 0
        ? 0.0
        : (seconds / widget.totalSeconds).clamp(0.0, 1.0);
    final color = seconds <= 3
        ? const Color(colorDanger)
        : (seconds <= 5
              ? const Color(0xFFFF9800)
              : const Color(colorActiveGold));
    return Semantics(
      label: widget.isPaused
          ? 'Auction timer paused'
          : 'Auction timer: $seconds seconds',
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final scale = _urgent ? 1 + .045 * _pulse.value : 1.0;
          return Transform.scale(scale: scale, child: child);
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 900),
                tween: Tween<double>(begin: 0, end: progress),
                builder: (context, animatedProgress, _) => CustomPaint(
                  size: Size.square(widget.size),
                  painter: _CountdownRingPainter(
                    progress: animatedProgress,
                    color: color,
                    dimmed: !widget.isActive || widget.isPaused,
                  ),
                ),
              ),
              Container(
                width: widget.size * .70,
                height: widget.size * .70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(colorFrame),
                  border: Border.all(color: const Color(colorInk), width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(colorGoldRim),
                      spreadRadius: 1,
                      blurRadius: 0,
                    ),
                  ],
                ),
              ),
              Positioned(
                top: widget.size * .12,
                child: ElementBadge.icon(
                  GameIconId.gavel,
                  size: widget.size * .38,
                  monochromeColor: const Color(0xFFFFE293),
                ),
              ),
              Positioned(
                bottom: widget.size * .055,
                child: OutlinedText(
                  text: '$seconds',
                  fontSize: widget.size * .25,
                  strokeWidth: 1.8,
                  letterSpacing: 0,
                  shadowOffset: null,
                ),
              ),
              if (widget.isPaused)
                Positioned(
                  bottom: -1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(colorInk),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: const Color(colorGoldRim),
                        width: .8,
                      ),
                    ),
                    child: const Text(
                      'PAUSED',
                      style: TextStyle(
                        color: Color(0xFFFFE293),
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  const _CountdownRingPainter({
    required this.progress,
    required this.color,
    required this.dimmed,
  });
  final double progress;
  final Color color;
  final bool dimmed;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 3;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final ringWidth = math.max(4.0, size.shortestSide * .1);
    final track = Paint()
      ..color = const Color(colorInk)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth;
    final arc = Paint()
      ..color = (dimmed ? color.withValues(alpha: .48) : color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, arc);
    final shine = Paint()
      ..color = const Color(0x99FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawArc(
      rect.deflate(2),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      shine,
    );
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.dimmed != dimmed;
}
