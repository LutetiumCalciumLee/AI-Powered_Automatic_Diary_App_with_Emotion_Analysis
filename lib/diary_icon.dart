import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum DiaryGlyph { lock, back, forward, home, book, pencil, settings }

/// Uses the same 24-unit paths as the Android app's DiaryUi.kt.
class DiaryIcon extends StatelessWidget {
  const DiaryIcon(this.glyph, {super.key, required this.color, this.size = 24});

  final DiaryGlyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DiaryIconPainter(glyph, color, size),
  );
}

class _DiaryIconPainter extends CustomPainter {
  const _DiaryIconPainter(this.glyph, this.color, this.extent);

  final DiaryGlyph glyph;
  final Color color;
  final double extent;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(extent, size.shortestSide);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2)
      ..scale(side / 24);
    switch (glyph) {
      case DiaryGlyph.lock:
        paint.strokeWidth = 1.9;
        path
          ..moveTo(6.6, 10.8)
          ..lineTo(6.6, 7.3)
          ..cubicTo(6.6, -.2, 17.4, -.2, 17.4, 7.3)
          ..lineTo(17.4, 10.8);
        canvas.drawPath(path, paint);
        canvas.drawRRect(
          RRect.fromLTRBXY(4.1, 10, 19.9, 23.5, 2, 2),
          paint..style = PaintingStyle.fill,
        );
      case DiaryGlyph.back:
      case DiaryGlyph.forward:
        final start = glyph == DiaryGlyph.back ? 15.0 : 9.0;
        path
          ..moveTo(start, 5)
          ..lineTo(24 - start, 12)
          ..lineTo(start, 19);
        canvas.drawPath(path, paint);
      case DiaryGlyph.home:
        path
          ..moveTo(1, 11.5)
          ..lineTo(12, 2)
          ..lineTo(23, 11.5)
          ..moveTo(4, 9)
          ..lineTo(4, 22)
          ..lineTo(20, 22)
          ..lineTo(20, 9)
          ..moveTo(18, 6.5)
          ..lineTo(18, 3);
        canvas.drawPath(path, paint);
        canvas.drawRRect(
          RRect.fromLTRBXY(9, 13, 15, 22, .6, .6),
          paint..style = PaintingStyle.fill,
        );
      case DiaryGlyph.book:
        path
          ..moveTo(12, 5)
          ..cubicTo(9, 2, 4, 2, 2, 3.8)
          ..lineTo(2, 20.6)
          ..cubicTo(5, 18.8, 9, 19, 12, 21.5)
          ..cubicTo(15, 19, 19, 18.8, 22, 20.6)
          ..lineTo(22, 3.8)
          ..cubicTo(20, 2, 15, 2, 12, 5)
          ..lineTo(12, 21.5);
        canvas.drawPath(path, paint);
      case DiaryGlyph.pencil:
        path
          ..moveTo(3, 21)
          ..lineTo(4.3, 16.4)
          ..lineTo(16.8, 3.9)
          ..lineTo(20.1, 7.2)
          ..lineTo(7.6, 19.7)
          ..close()
          ..moveTo(17.8, 2.9)
          ..lineTo(19.5, 1.3)
          ..quadraticBezierTo(20.1, .8, 20.7, 1.3)
          ..lineTo(22.7, 3.3)
          ..quadraticBezierTo(23.2, 3.9, 22.7, 4.5)
          ..lineTo(21.1, 6.2)
          ..close();
        canvas.drawPath(path, paint..style = PaintingStyle.fill);
      case DiaryGlyph.settings:
        for (var i = 0; i < 32; i++) {
          final angle = math.pi * i / 16;
          final radius = i % 4 == 1 || i % 4 == 2 ? 9.5 : 7.7;
          final x = 12 + math.cos(angle) * radius;
          final y = 12 + math.sin(angle) * radius;
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(path..close(), paint);
        canvas.drawCircle(const Offset(12, 12), 3.2, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiaryIconPainter oldDelegate) =>
      glyph != oldDelegate.glyph ||
      color != oldDelegate.color ||
      extent != oldDelegate.extent;
}
