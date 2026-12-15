import 'package:material_ui/material_ui.dart';

import 'diary.dart';

const ink = Color(0xff302943);
const muted = Color(0xff706982);
const violet = Color(0xff6b50be);
const lilac = Color(0xfff0ebff);
const line = Color(0xffe9e5f1);
const paper = Color(0xfff9f8fc);
const danger = Color(0xffb13950);
const heading = TextStyle(
  fontSize: 21,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.7,
  color: ink,
);
const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink);
const hint = TextStyle(fontSize: 13, color: muted, height: 1.6);
const gap = SizedBox(height: 16);

ThemeData diaryTheme() {
  final base = ThemeData(
    fontFamily: 'Noto Sans KR',
    colorScheme: ColorScheme.fromSeed(
      seedColor: violet,
      primary: violet,
      surface: Colors.white,
      onSurface: ink,
      error: danger,
    ),
    scaffoldBackgroundColor: paper,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: line),
  );
  return base.copyWith(
    dialogTheme: const DialogThemeData(
      constraints: BoxConstraints(minWidth: 280, maxWidth: 520),
      backgroundColor: Colors.white,
    ),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    appBarTheme: const AppBarThemeData(
      backgroundColor: paper,
      centerTitle: true,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Noto Sans KR',
        color: ink,
        fontWeight: FontWeight.w700,
        fontSize: 18,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        textStyle: const TextStyle(
          fontFamily: 'Noto Sans KR',
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      hintStyle: hint,
      contentPadding: const EdgeInsets.all(16),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: violet, width: 1.5),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = 22,
    this.color = Colors.white,
  });
  final Widget child;
  final double padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    width: double.infinity,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x060f0937),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.width = 690});
  final List<Widget> children;
  final double width;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 460 ? 16 : 28,
        vertical: 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.large = false});
  final bool large;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.auto_stories_rounded, size: large ? 33 : 28, color: violet),
      const SizedBox(width: 8),
      Text.rich(
        const TextSpan(
          text: 'di',
          children: [
            TextSpan(
              text: 'AI',
              style: TextStyle(color: violet),
            ),
            TextSpan(text: 'ry'),
          ],
        ),
        style: TextStyle(
          fontSize: large ? 30 : 25,
          color: ink,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.15,
        ),
      ),
    ],
  );
}

extension MoodStyle on Mood {
  Color get color => switch (this) {
    Mood.good => const Color(0xff93dfbe),
    Mood.neutral => const Color(0xffffd979),
    Mood.bad => const Color(0xffffaa9e),
  };
}

class Face extends StatelessWidget {
  const Face(this.mood, {super.key, this.size = 28});
  final Mood mood;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: mood.label,
    image: true,
    child: CustomPaint(size: Size.square(size), painter: _FacePainter(mood)),
  );
}

class _FacePainter extends CustomPainter {
  const _FacePainter(this.mood);
  final Mood mood;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    final paint = Paint()..color = mood.color;
    canvas.drawCircle(const Offset(16, 16), 15.5, paint);
    paint.color = ink;
    for (final x in [10.5, 21.5]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 13), width: 2.8, height: 4.3),
        paint,
      );
    }
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final height = mood == Mood.good ? 18.5 : 21.0;
    final bend = switch (mood) {
      Mood.good => 26.0,
      Mood.neutral => 21.0,
      Mood.bad => 15.0,
    };
    canvas.drawPath(
      Path()
        ..moveTo(11.5, height)
        ..quadraticBezierTo(16, bend, 20.5, height),
      paint,
    );
  }

  @override
  bool shouldRepaint(_FacePainter oldDelegate) => mood != oldDelegate.mood;
}

void notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String text,
  String action, {
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: heading),
        content: Text(text, style: const TextStyle(height: 1.6)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: danger)
                : null,
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
