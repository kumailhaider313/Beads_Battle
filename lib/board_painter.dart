import 'package:flutter/material.dart';

class BoardPainter extends CustomPainter {
  final double padding;
  BoardPainter({this.padding = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = const Color(0xFF4E342E)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    double drawWidth = size.width - (2 * padding);
    double step = drawWidth / 4;

    // Grid
    for (int i = 0; i < 5; i++) {
      double pos = padding + (i * step);
      canvas.drawLine(Offset(padding, pos), Offset(size.width - padding, pos), paint);
      canvas.drawLine(Offset(pos, padding), Offset(pos, size.height - padding), paint);
    }

    // Major Diagonals
    canvas.drawLine(Offset(padding, padding), Offset(size.width - padding, size.height - padding), paint);
    canvas.drawLine(Offset(size.width - padding, padding), Offset(padding, size.height - padding), paint);

    // X in every 2x2 section
    for (int r = 0; r < 2; r++) {
      for (int c = 0; c < 2; c++) {
        double x = padding + (r * 2) * step;
        double y = padding + (c * 2) * step;
        double span = 2 * step;
        canvas.drawLine(Offset(x + span, y), Offset(x, y + span), paint);
        canvas.drawLine(Offset(x, y), Offset(x + span, y + span), paint);
      }
    }

    // Intersection Points (small dots)
    Paint dotPaint = Paint()..color = const Color(0xFF3E2723);
    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 5; c++) {
        canvas.drawCircle(Offset(padding + c * step, padding + r * step), 4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
