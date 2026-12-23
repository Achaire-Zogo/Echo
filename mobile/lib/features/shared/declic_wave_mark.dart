import 'package:flutter/material.dart';

import '../../core/theme/declic_theme.dart';

class DeclicWaveMark extends StatelessWidget {
  const DeclicWaveMark({super.key, this.size = 76, this.color = DeclicPalette.wave});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DeclicWavePainter(color: color),
      ),
    );
  }
}

class _DeclicWavePainter extends CustomPainter {
  const _DeclicWavePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .28, size.height * .5);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .055
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, size.width * .09, paint..style = PaintingStyle.fill);
    paint.style = PaintingStyle.stroke;

    for (final factor in [.24, .39, .54]) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: size.width * factor),
        -1.1,
        2.2,
        false,
        paint..color = color.withValues(alpha: 1 - factor),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DeclicWavePainter oldDelegate) =>
      oldDelegate.color != color;
}
