import 'package:material_ui/material_ui.dart';

import 'diary.dart';

export 'diary_icon.dart';

// Shared by the Kotlin-style title bar, calendar, cards and editor.
const blue = Color(0xff0079ef);
const ink = Color(0xff17171b);
const muted = Color(0xff65656d);
const card = Color(0xfff1f0f5);
const nav = Color(0xfff8f8fa);
const field = Color(0xfff6f6f9);
const line = Color(0xffdcdce3);
const paper = Colors.white;
const danger = Color(0xffba392f);
const heading = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.bold,
  color: ink,
);
const label = TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: ink);
const hint = TextStyle(fontSize: 13, color: muted, height: 1.45);
const gap = SizedBox(height: 16);

String shortDate(DateTime date) => '${monthLabel(date)} ${date.day}일';

extension MoodStyle on Mood {
  String get emoji => switch (this) {
    Mood.good => '😊',
    Mood.neutral => '🤔',
    Mood.bad => '😠',
  };
  Color get foreground => switch (this) {
    Mood.good => const Color(0xff16834f),
    Mood.neutral => const Color(0xff936607),
    Mood.bad => const Color(0xffb74133),
  };
  Color get background => switch (this) {
    Mood.good => const Color(0xffc5ebd5),
    Mood.neutral => const Color(0xffffedaf),
    Mood.bad => const Color(0xffffd4cb),
  };
}

ThemeData diaryTheme() {
  final base = ThemeData(
    fontFamily: 'Noto Sans KR',
    fontFamilyFallback: const ['Diary Emoji'],
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      primary: blue,
      onPrimary: Colors.white,
      surface: paper,
      onSurface: ink,
      error: danger,
    ),
    scaffoldBackgroundColor: paper,
    splashColor: const Color(0x240079ef),
    visualDensity: VisualDensity.standard,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: line),
  );
  return base.copyWith(
    dialogTheme: const DialogThemeData(
      constraints: BoxConstraints(minWidth: 280, maxWidth: 480),
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Noto Sans KR',
        fontSize: 19,
        color: ink,
        fontWeight: FontWeight.bold,
      ),
    ),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    appBarTheme: const AppBarThemeData(
      backgroundColor: paper,
      centerTitle: true,
      toolbarHeight: 44,
      scrolledUnderElevation: 0,
      elevation: 0,
      foregroundColor: blue,
      titleTextStyle: TextStyle(
        fontFamily: 'Noto Sans KR',
        color: ink,
        fontWeight: FontWeight.bold,
        fontSize: 16,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(
          fontFamily: 'Noto Sans KR',
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: paper,
      hintStyle: hint,
      contentPadding: const EdgeInsets.all(12),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: blue)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      width: 280,
    ),
  );
}

class DiaryTitle extends StatelessWidget {
  const DiaryTitle(this.text, {super.key, this.action});
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        Center(
          child: Semantics(header: true, child: Text(text, style: heading)),
        ),
        if (action != null)
          Positioned(right: 9, top: 0, bottom: 0, width: 48, child: action!),
      ],
    ),
  );
}

void notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        duration: const Duration(seconds: 2),
      ),
    );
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
