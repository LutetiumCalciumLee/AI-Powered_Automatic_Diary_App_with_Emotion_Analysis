// Regenerate the launcher icons with flutter test tool/icons.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

Future<void> render(String name, int size) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(size / 100);
  final paint = Paint()..color = const Color(0xff6b50be);
  canvas.drawPaint(paint);
  paint
    ..color = const Color(0xfffffcf7)
    ..strokeWidth = 4.5
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(
    Path()
      ..moveTo(50, 32)
      ..quadraticBezierTo(36, 22, 19, 25)
      ..lineTo(19, 69)
      ..quadraticBezierTo(36, 66, 50, 76)
      ..quadraticBezierTo(64, 66, 81, 69)
      ..lineTo(81, 25)
      ..quadraticBezierTo(64, 22, 50, 32)
      ..lineTo(50, 76),
    paint,
  );
  paint
    ..color = const Color(0xffffda84)
    ..style = PaintingStyle.fill;
  canvas.drawPath(
    Path()
      ..moveTo(65, 34)
      ..quadraticBezierTo(66, 45, 75, 46)
      ..quadraticBezierTo(66, 47, 65, 58)
      ..quadraticBezierTo(64, 47, 55, 46)
      ..quadraticBezierTo(64, 45, 65, 34),
    paint,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = await image.toByteData(format: ImageByteFormat.png);
  await File(name).writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}

void main() {
  test('Generate app icons', () async {
    await render('web/favicon.png', 48);
    for (final icon in jsonDecode(
      File('web/manifest.json').readAsStringSync(),
    )['icons']) {
      await render(
        'web/${icon['src']}',
        int.parse(icon['sizes'].split('x').first),
      );
    }
    const appIcons = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    for (final icon in jsonDecode(
      File('$appIcons/Contents.json').readAsStringSync(),
    )['images']) {
      final pixels =
          double.parse(icon['size'].split('x').first) *
          int.parse(icon['scale'][0]);
      await render('$appIcons/${icon['filename']}', pixels.round());
    }
    for (final icon in const {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await render(
        'android/app/src/main/res/mipmap-${icon.key}/ic_launcher.png',
        icon.value,
      );
    }
  });
}
