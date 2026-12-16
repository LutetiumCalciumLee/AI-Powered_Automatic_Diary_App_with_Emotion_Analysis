import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'diary.dart';
import 'home.dart';
import 'pages.dart';
import 'style.dart';
import 'vault.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Noto Sans KR',
      'Diary Emoji',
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
  final pin = TextEditingController();
  final focus = FocusNode();
  String? first;
  String? error;
  bool busy = false;

  @override
  void dispose() {
    focus.dispose();
    pin.dispose();
    super.dispose();
  }

  void reset({String? message, bool startOver = false}) {
    pin.clear();
    setState(() {
      if (startOver) first = null;
      error = message;
      busy = false;
    });
    focus.requestFocus();
  }

  Future<void> submit() async {
    if (busy) return;
    final value = pin.text;
    final vault = widget.vault;
    if (value.length != 4) {
      setState(() => error = '숫자 4자리를 입력해 주세요.');
      focus.requestFocus();
      return;
    }
    if (!vault.hasPin) {
      if (first == null) {
        first = value;
        reset();
        return;
      }
      if (first != value) {
        reset(message: '앞서 입력한 번호와 달라요. 다시 입력해 주세요.');
        return;
      }
    }
    focus.unfocus();
    setState(() => busy = true);
    try {
      String data = '[]';
      if (vault.hasPin) {
        data = (await vault.unlock(value))!;
      } else {
        await vault.create(value, data);
      }
      final diary = Diary.decode(data, vault.write);
      if (mounted) widget.onOpen(diary);
    } catch (e) {
      vault.lock();
      if (mounted) {
        reset(
          message: e is FormatException
              ? e.message
              : '저장소에 접근할 수 없어요. 다시 시도해 주세요.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final login = widget.vault.hasPin;
    final confirming = !login && first != null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const DiaryTitle('당신이 맞나요?'),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 500),
                    padding: const EdgeInsets.fromLTRB(17, 36, 17, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: DiaryIcon(
                            DiaryGlyph.lock,
                            color: blue,
                            size: 62,
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(
                          login
                              ? '4자리 비밀번호를 입력하세요'
                              : confirming
                              ? '같은 비밀번호를 한 번 더 입력하세요'
                              : '4자리 비밀번호를 설정하세요',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        gap,
                        PinField(
                          controller: pin,
                          focusNode: focus,
                          enabled: !busy,
                          hintText: confirming ? '비밀번호 확인' : '비밀번호',
                          onSubmitted: (_) => submit(),
                          onChanged: (_) {
                            if (error != null) setState(() => error = null);
                          },
                        ),
                        if (error != null)
                          Semantics(
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                error!,
                                textAlign: TextAlign.center,
                                style: hint.copyWith(color: danger),
                              ),
                            ),
                          ),
                        const SizedBox(height: 23),
                        SizedBox(
                          height: 49,
                          child: FilledButton(
                            onPressed: busy ? null : submit,
                            child: busy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    login
                                        ? '로그인'
                                        : confirming
                                        ? '확인'
                                        : '비밀번호 설정',
                                  ),
                          ),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : confirming
                              ? () => reset(startOver: true)
                              : () => widget.onOpen(demoDiary()),
                          style: TextButton.styleFrom(
                            foregroundColor: muted,
                            minimumSize: const Size(48, 44),
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            confirming ? '처음부터' : '예시 일기 둘러보기',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
