// Regenerate the launcher icons with flutter test tool/icons.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

// Same 48-unit book mark and corner radius as Android's ic_launcher.xml.
Future<void> render(String name, int size, {bool masked = false}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(size / 48);
  final paint = Paint()..color = const Color(0xff0079ef);
  if (masked) {
    // iOS and maskable web icons use a full-bleed background.
    canvas.drawPaint(paint);
  } else {
    canvas.drawRRect(RRect.fromLTRBXY(1, 1, 47, 47, 13, 13), paint);
  }
  paint
    ..color = const Color(0xffffffff)
    ..strokeWidth = 2.4
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(
    Path()
      ..moveTo(24, 16)
      ..cubicTo(21, 13, 16, 12, 11, 13)
      ..lineTo(11, 32)
      ..cubicTo(16, 31, 21, 32, 24, 35)
      ..cubicTo(27, 32, 32, 31, 37, 32)
      ..lineTo(37, 13)
      ..cubicTo(32, 12, 27, 13, 24, 16)
      ..lineTo(24, 35),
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
        masked: icon['purpose'] == 'maskable',
      );
    }
    const appIcons = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    for (final icon in jsonDecode(
      File('$appIcons/Contents.json').readAsStringSync(),
    )['images']) {
      final pixels =
          double.parse(icon['size'].split('x').first) *
          int.parse(icon['scale'][0]);
      await render(
        '$appIcons/${icon['filename']}',
        pixels.round(),
        masked: true,
      );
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
