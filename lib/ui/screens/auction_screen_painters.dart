part of 'auction_screen.dart';

class _HallBackdrop extends StatelessWidget {
  const _HallBackdrop();

  @override
  Widget build(BuildContext context) => const CustomPaint(
    foregroundPainter: _HallPainter(),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppPalette.headerTealTop,
            AppPalette.panelBase,
            AppPalette.backdrop,
          ],
        ),
      ),
    ),
  );
}

class _HallPainter extends CustomPainter {
  const _HallPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader =
          const RadialGradient(
            colors: [Color(0x55FFE47A), Color(0x00FFE47A)],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .5, size.height * .22),
              radius: size.width * .65,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);
    final arch = Paint()
      ..color = const Color(0x1EFFE47A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var i = 0; i < 3; i++) {
      final rect = Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .5),
        width: size.width * (.34 + i * .16),
        height: size.height * (1.2 + i * .2),
      );
      canvas.drawArc(rect, math.pi, math.pi, false, arch);
    }
  }

  @override
  bool shouldRepaint(covariant _HallPainter oldDelegate) => false;
}
