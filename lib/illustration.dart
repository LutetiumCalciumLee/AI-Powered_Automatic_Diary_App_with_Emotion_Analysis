import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Scalable, text-free artwork used on the welcome page and the empty calendar.
class ReadingBunny extends StatelessWidget {
  const ReadingBunny({super.key});

  @override
  Widget build(BuildContext context) => const FittedBox(
    fit: BoxFit.contain,
    child: CustomPaint(size: Size(440, 342), painter: _NightSky()),
  );
}

class _NightSky extends CustomPainter {
  const _NightSky();

  @override
  void paint(Canvas canvas, Size size) {
    const milk = Color(0xfffffcf5);
    const outline = Color(0xff4c3a64);
    const gold = Color(0xffffde81);
    final paint = Paint()
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void fill(Color color) {
      paint
        ..color = color
        ..style = PaintingStyle.fill;
    }

    void path(Path shape, Color color, {bool border = false}) {
      fill(color);
      canvas.drawPath(shape, paint);
      if (border) {
        paint
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.8;
        canvas.drawPath(shape, paint);
      }
    }

    void oval(
      double x,
      double y,
      double w,
      double h,
      Color color, {
      bool border = false,
    }) => path(
      Path()
        ..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h)),
      color,
      border: border,
    );
    void star(double x, double y, double r, Color color) {
      final shape = Path()..moveTo(x, y - r);
      for (final (a, b) in [(1, 0), (0, 1), (-1, 0), (0, -1)]) {
        shape.quadraticBezierTo(x, y, x + a * r, y + b * r);
      }
      path(shape, color);
    }

    // A crescent and layers of soft clouds behind the book.
    oval(337, 66, 104, 104, const Color(0x36fff4c9));
    path(
      Path()
        ..moveTo(338, 24)
        ..cubicTo(290, 24, 281, 94, 331, 105)
        ..quadraticBezierTo(364, 112, 380, 81)
        ..cubicTo(344, 94, 316, 54, 338, 24),
      const Color(0xffffecab),
    );
    for (final (x, y, r) in [
      (58.0, 140.0, 16.0),
      (114.0, 72.0, 20.0),
      (270.0, 42.0, 9.0),
      (379.0, 145.0, 13.0),
      (324.0, 165.0, 16.0),
      (32.0, 238.0, 11.0),
    ]) {
      star(x, y, r, r > 15 ? gold : milk);
    }
    for (final (x, y) in [
      (36, 99),
      (77, 181),
      (106, 124),
      (158, 37),
      (259, 9),
      (308, 130),
      (401, 88),
      (363, 187),
      (55, 65),
    ]) {
      oval(x.toDouble(), y.toDouble(), 5, 5, milk);
    }
    path(
      Path()
        ..moveTo(10, 213)
        ..quadraticBezierTo(20, 197, 39, 200)
        ..cubicTo(47, 163, 97, 167, 111, 202)
        ..quadraticBezierTo(150, 199, 153, 221)
        ..quadraticBezierTo(67, 230, 10, 213),
      const Color(0x81ffffff),
    );
    path(
      Path()
        ..moveTo(291, 246)
        ..quadraticBezierTo(293, 222, 332, 222)
        ..cubicTo(336, 178, 394, 177, 401, 219)
        ..quadraticBezierTo(424, 218, 433, 240)
        ..quadraticBezierTo(393, 253, 291, 246),
      const Color(0x98ffffff),
    );
    oval(221, 302, 325, 42, const Color(0x276f4bbc));
    oval(221, 303, 230, 24, const Color(0x387159ad));

    // Rabbit silhouette with the ears and the face in one continuous stroke.
    oval(219, 258, 159, 95, milk, border: true);
    path(
      Path()
        ..moveTo(156, 131)
        ..cubicTo(114, 30, 168, -17, 205, 107)
        ..quadraticBezierTo(219, 103, 235, 106)
        ..cubicTo(260, -9, 323, 21, 283, 130)
        ..cubicTo(345, 200, 284, 240, 220, 240)
        ..cubicTo(148, 240, 96, 192, 156, 131)
        ..close(),
      milk,
      border: true,
    );
    const rose = Color(0xffffb8b5);
    path(
      Path()
        ..moveTo(170, 112)
        ..cubicTo(140, 41, 168, 32, 190, 106)
        ..quadraticBezierTo(176, 109, 170, 112),
      rose,
    );
    path(
      Path()
        ..moveTo(249, 107)
        ..cubicTo(266, 37, 299, 37, 269, 113)
        ..quadraticBezierTo(258, 108, 249, 107),
      rose,
    );
    for (final x in [185.0, 255.0]) {
      oval(x, 165, 9, 14, outline);
      oval(x - 1, 162, 3, 3, milk);
    }
    oval(160, 180, 25, 14, rose);
    oval(280, 180, 25, 14, rose);
    paint
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6;
    canvas.drawPath(
      Path()
        ..moveTo(211, 176)
        ..quadraticBezierTo(215, 184, 220, 177)
        ..quadraticBezierTo(225, 184, 229, 176),
      paint,
    );

    // Open journal, page edges and a little bookmark.
    path(
      Path()
        ..moveTo(140, 190)
        ..quadraticBezierTo(190, 185, 220, 212)
        ..quadraticBezierTo(250, 185, 300, 190)
        ..lineTo(298, 245)
        ..lineTo(143, 245)
        ..close(),
      milk,
      border: true,
    );
    path(
      Path()
        ..moveTo(132, 203)
        ..quadraticBezierTo(182, 197, 220, 222)
        ..quadraticBezierTo(258, 197, 308, 203)
        ..lineTo(298, 288)
        ..quadraticBezierTo(253, 284, 220, 304)
        ..quadraticBezierTo(185, 284, 142, 288)
        ..close(),
      const Color(0xff8964d6),
      border: true,
    );
    paint
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6;
    canvas.drawLine(const Offset(220, 222), const Offset(220, 302), paint);
    path(
      Path()
        ..moveTo(181, 293)
        ..lineTo(180, 316)
        ..lineTo(189, 310)
        ..lineTo(196, 317)
        ..lineTo(197, 297)
        ..close(),
      gold,
      border: true,
    );
    star(262, 247, 18, gold);
    star(282, 230, 7, milk);
    for (final sign in [-1, 1]) {
      canvas.save();
      canvas.translate(220 + sign * 80, 242);
      canvas.rotate(sign * math.pi / 5);
      oval(0, 0, 34, 47, milk, border: true);
      canvas.restore();
      canvas.save();
      canvas.translate(220 + sign * 88, 284);
      canvas.rotate(sign * .3);
      oval(0, 0, 46, 52, milk, border: true);
      canvas.restore();
    }
    star(92, 265, 16, milk);
    star(359, 277, 19, gold);
  }

  @override
  bool shouldRepaint(_NightSky oldDelegate) => false;
}
