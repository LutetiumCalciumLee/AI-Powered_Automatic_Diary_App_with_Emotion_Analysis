import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'diary.dart';
import 'home.dart';
import 'illustration.dart';
import 'style.dart';
import 'vault.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Noto Sans KR',
    ], await rootBundle.loadString('assets/OFL.txt'));
  });
  runApp(const DiaryApp());
}

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key, this.vault});
  final Vault? vault;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'diAIry',
    theme: diaryTheme(),
    debugShowCheckedModeBanner: false,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('ko')],
    home: _Gate(vault: vault),
  );
}

class _Gate extends StatefulWidget {
  const _Gate({this.vault});
  final Vault? vault;

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  late Future<Vault> opening = widget.vault == null
      ? Vault.open()
      : Future.value(widget.vault);
  Diary? diary;

  @override
  Widget build(BuildContext context) => FutureBuilder<Vault>(
    future: opening,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('일기 저장소를 열 수 없어요.', style: heading),
                gap,
                FilledButton(
                  onPressed: () => setState(() => opening = Vault.open()),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        );
      }
      final vault = snapshot.data;
      if (vault == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (diary != null) {
        return Home(
          diary: diary!,
          vault: vault,
          onLock: () {
            ScaffoldMessenger.of(context).clearSnackBars();
            vault.lock();
            setState(() => diary = null);
          },
        );
      }
      return _Welcome(
        vault: vault,
        onOpen: (value) => setState(() => diary = value),
      );
    },
  );
}

class _Welcome extends StatefulWidget {
  const _Welcome({required this.vault, required this.onOpen});
  final Vault vault;
  final ValueChanged<Diary> onOpen;
  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> {
  String pin = '';
  String? first;
  String? error;
  bool busy = false;

  Future<void> input(String key) async {
    if (busy) return;
    setState(() {
      error = null;
      if (key == 'back') {
        if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
      } else if (key == 'reset') {
        pin = '';
        first = null;
      } else {
        pin += key;
      }
    });
    if (pin.length < 4) return;
    final vault = widget.vault;
    if (!vault.hasPin) {
      if (first == null) {
        setState(() {
          first = pin;
          pin = '';
        });
        return;
      }
      if (pin != first) {
        setState(() {
          pin = '';
          error = '앞서 입력한 번호와 달라요. 다시 입력해 주세요.';
        });
        return;
      }
    }
    setState(() => busy = true);
    try {
      String data = '[]';
      if (vault.hasPin) {
        data = (await vault.unlock(pin))!;
      } else {
        await vault.create(pin, data);
      }
      final diary = Diary.decode(data, vault.write);
      if (mounted) widget.onOpen(diary);
    } catch (e) {
      vault.lock();
      if (mounted) {
        setState(() {
          busy = false;
          pin = '';
          error = e is FormatException
              ? e.message
              : '저장소에 접근할 수 없어요. 다시 시도해 주세요.';
        });
      }
    }
  }

  KeyEventResult keyboard(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.character ?? '';
    if (RegExp(r'^\d$').hasMatch(key)) {
      input(key);
    } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
      input('back');
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Focus(
      autofocus: true,
      onKeyEvent: keyboard,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 810;
            final compact = box.maxHeight < 755;
            final pad = keypad(compact && !wide);
            if (!wide) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      height: compact ? 167 : 225,
                      decoration: const BoxDecoration(
                        gradient: sky,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(40),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Brand(),
                                  SizedBox(height: 9),
                                  Text(
                                    '오늘 마음은\n어땠나요?',
                                    style: TextStyle(
                                      fontSize: 23,
                                      height: 1.33,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Flexible(
                            flex: 2,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 270),
                              child: const ReadingBunny(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 18 : 28),
                    pad,
                    const SizedBox(height: 18),
                  ],
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(34),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(36),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x156752a8),
                        blurRadius: 55,
                        offset: Offset(0, 20),
                      ),
                    ],
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: const BoxDecoration(gradient: sky),
                            padding: const EdgeInsets.fromLTRB(42, 42, 32, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Brand(large: true),
                                const SizedBox(height: 36),
                                const Text(
                                  '오늘 마음은\n어땠나요?',
                                  style: TextStyle(
                                    fontSize: 39,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.8,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  '짧은 메모와 대화로 하루를 기록해 보세요.',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Color(0xff574c7b),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 312,
                                  child: const Center(child: ReadingBunny()),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 25),
                              child: pad,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  static const sky = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xfff0eaff), Color(0xffded4ff), Color(0xffc9b8f9)],
  );

  Widget keypad(bool small) {
    final hasPin = widget.vault.hasPin;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 332),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!small) ...[
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: lilac,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: violet,
                  size: 24,
                ),
              ),
              gap,
            ],
            Text(
              hasPin
                  ? '일기장 열기'
                  : first == null
                  ? '비밀번호 설정'
                  : '비밀번호 확인',
              style: heading.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 7),
            Text(
              error ??
                  (hasPin
                      ? '숫자 4자리를 입력해 주세요.'
                      : first == null
                      ? '일기장을 잠글 숫자 4자리를 정해 주세요.'
                      : '같은 번호를 한 번 더 입력해 주세요.'),
              textAlign: TextAlign.center,
              style: hint.copyWith(color: error == null ? muted : danger),
            ),
            SizedBox(height: small ? 15 : 25),
            SizedBox(
              height: 18,
              child: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Semantics(
                      label: '비밀번호 ${pin.length}자리 입력',
                      liveRegion: true,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 0; i < 4; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 110),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < pin.length
                                    ? violet
                                    : const Color(0xffe4dff0),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            SizedBox(height: small ? 12 : 22),
            for (final keys in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              ['reset', '0', 'back'],
            ])
              Row(
                children: [
                  for (final key in keys)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: SizedBox(
                          height: small ? 49 : 57,
                          child: TextButton(
                            onPressed: busy ? null : () => input(key),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: key.length == 1
                                  ? (MediaQuery.sizeOf(context).width < 810
                                        ? Colors.white
                                        : paper)
                                  : Colors.transparent,
                              foregroundColor: ink,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: key == 'back'
                                ? const Icon(
                                    Icons.backspace_outlined,
                                    semanticLabel: '한 자리 지우기',
                                    color: muted,
                                    size: 21,
                                  )
                                : key == 'reset'
                                ? const Text('처음부터', style: hint)
                                : Text(
                                    key,
                                    style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            SizedBox(height: small ? 6 : 18),
            TextButton.icon(
              onPressed: busy ? null : () => widget.onOpen(demoDiary()),
              icon: const Icon(Icons.auto_stories_outlined, size: 19),
              label: const Text('예시 일기 둘러보기'),
            ),
          ],
        ),
      ),
    );
  }
}
