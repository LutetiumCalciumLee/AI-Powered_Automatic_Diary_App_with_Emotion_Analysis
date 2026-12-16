import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'diary.dart';
import 'style.dart';
import 'vault.dart';

// Skip the export header without changing the stored chat.
String transcriptPreview(String text) {
  final lines = LineSplitter.split(text)
      .skipWhile((line) {
        final value = line.trim();
        return value.isEmpty ||
            value.endsWith('님과 카카오톡 대화') ||
            value.startsWith('저장한 날짜') ||
            (value.startsWith('---') &&
                value.endsWith('---') &&
                value.contains('년'));
      })
      .take(5)
      .toList();
  final excerpt = lines.isEmpty
      ? text
      : [...lines.take(4), if (lines.length > 4) '…'].join('\n');
  if (excerpt.length <= 512) return excerpt;
  final end = (excerpt.codeUnitAt(511) & 0xfc00) == 0xd800 ? 511 : 512;
  return '${excerpt.substring(0, end).trimRight()}…';
}

const _bodyStyle = TextStyle(fontSize: 14, color: ink, height: 1.55);
const _actionStyle = TextStyle(fontSize: 15, color: blue);

class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.entry, required this.onOpen});
  final Entry entry;
  final VoidCallback onOpen;

  String get _preview {
    if (entry.body.trim().isNotEmpty) return entry.body;
    final first = entry.cards.values.firstOrNull;
    if (first != null && first.trim().isNotEmpty) return first;
    return transcriptPreview(entry.transcript);
  }

  @override
  Widget build(BuildContext context) {
    final mood = entry.mood;
    final preview = _preview;
    return Material(
      color: card,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(shortDate(entry.date), style: heading)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: mood.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${mood.emoji} ${mood.label}',
                      style: const TextStyle(fontSize: 13, color: ink),
                    ),
                  ),
                ],
              ),
              if (preview.trim().isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(
                  preview,
                  style: _bodyStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class Detail extends StatelessWidget {
  const Detail({super.key, required this.entry});
  final Entry entry;

  static const _icons = {
    '요약': '📝',
    '상황 설명': '📄',
    '감정 표현': '😊',
    '공감과 인정': '👏',
    '따뜻한 위로': '🤗',
    '실용적 제안': '💡',
  };

  @override
  Widget build(BuildContext context) => _ReadingPage(
    title: '${shortDate(entry.date)}의 일기',
    onEdit: () => Navigator.pop(context, true),
    children: [
      if (entry.body.trim().isNotEmpty)
        _section(entry.mood.emoji, '일기 내용', entry.body),
      for (final section in entry.cards.entries)
        _section(_icons[section.key] ?? '📄', section.key, section.value),
      if (entry.transcript.trim().isNotEmpty)
        _section('💬', '카톡 원본', entry.transcript, chat: true),
    ],
  );

  Widget _section(
    String emoji,
    String title,
    String text, {
    bool chat = false,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ExcludeSemantics(
              child: Text(emoji, style: const TextStyle(fontSize: 17)),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Semantics(header: true, child: Text(title, style: label)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (chat)
          _transcript(text)
        else
          SelectableText(text, style: _bodyStyle),
      ],
    ),
  );
}

Widget _transcript(String text) => Container(
  padding: const EdgeInsets.all(7),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: line),
  ),
  child: SelectableText(
    text,
    style: const TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: ['Noto Sans KR', 'Diary Emoji'],
      fontSize: 12,
      height: 1.6,
      color: ink,
    ),
  ),
);

Future<void> showTranscript(BuildContext context, String text) =>
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _ReadingPage(title: '카톡 원본', children: [_transcript(text)]),
      ),
    );

class _ReadingPage extends StatelessWidget {
  const _ReadingPage({
    required this.title,
    required this.children,
    this.onEdit,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              SizedBox(
                height: 44,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 70,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        child: const Row(
                          children: [
                            SizedBox(width: 8),
                            DiaryIcon(DiaryGlyph.back, size: 20, color: blue),
                            SizedBox(width: 4),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('뒤로', style: _actionStyle),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: heading,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 70,
                      child: onEdit == null
                          ? null
                          : InkWell(
                              onTap: onEdit,
                              child: const Center(
                                child: Text('수정', style: _actionStyle),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

enum _Setting { pin, lock, info }

Future<bool> showDiarySettings(
  BuildContext context,
  Vault vault,
  bool demo,
) async {
  final choice = await showDialog<_Setting>(
    context: context,
    builder: (context) {
      Widget option(String title, _Setting action) => InkWell(
        onTap: () => Navigator.pop(context, action),
        child: Container(
          alignment: Alignment.centerLeft,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Text(title, style: const TextStyle(color: ink, fontSize: 16)),
        ),
      );
      return AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
        title: Row(
          children: [
            const Expanded(child: Text('설정', style: heading)),
            IconButton(
              tooltip: '앱 정보',
              onPressed: () => Navigator.pop(context, _Setting.info),
              icon: const Icon(Icons.info_outline, size: 20, color: muted),
            ),
          ],
        ),
        scrollable: true,
        contentPadding: const EdgeInsets.only(top: 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!demo) option('비밀번호 변경', _Setting.pin),
            option(demo ? '체험 종료' : '앱 잠그기', _Setting.lock),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('닫기'),
          ),
        ],
      );
    },
  );
  if (!context.mounted) return false;
  if (choice == _Setting.pin) {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _PinDialog(vault: vault),
    );
    if (context.mounted && changed == true) notify(context, '비밀번호를 변경했어요.');
  } else if (choice == _Setting.info) {
    await _showInfo(context, demo);
  }
  return choice == _Setting.lock;
}

Future<void> _showInfo(BuildContext context, bool demo) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('diAIry', style: heading),
    scrollable: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(demo ? '예시 일기장' : '내 기록 보관', style: label),
        const SizedBox(height: 8),
        Text(
          demo ? '체험을 마치면 여기에서 작성하거나 수정한 내용이 사라져요.' : '일기와 대화는 비밀번호로 암호화해 이 기기에만 보관해요. 비밀번호를 잊거나 앱 또는 브라우저 데이터를 지우면 기록을 복구할 수 없어요.',
          style: hint,
        ),
        gap,
        const Text('자동 일기', style: label),
        const SizedBox(height: 8),
        const Text(
          '기본 초안은 이 앱에서 핵심 문장을 골라 만들어요. AI로 쓰기를 선택하고 동의하면 로컬 Ollama가 초안을 작성해요. 저장 전 내용을 확인해 주세요.',
          style: hint,
        ),
        gap,
        const Text(
          'diAIry는 일상과 기분을 돌아보는 기록 도구예요. 의학적 진단이나 치료를 제공하지 않아요.',
          style: hint,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () =>
            showLicensePage(context: context, applicationName: 'diAIry'),
        child: const Text('오픈소스 라이선스'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('닫기'),
      ),
    ],
  ),
);

class PinField extends StatelessWidget {
  const PinField({
    super.key,
    required this.controller,
    this.hintText = '비밀번호',
    this.autofocus = false,
    this.enabled = true,
    this.onSubmitted,
    this.onChanged,
    this.textInputAction = TextInputAction.done,
    this.height = 42,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hintText;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final double height;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
      borderSide: BorderSide(color: Color(0xffdedee3)),
    );
    return SizedBox(
      height: height,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        enabled: enabled,
        obscureText: true,
        enableSuggestions: false,
        autocorrect: false,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(fontSize: 16, color: ink),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(fontSize: 16, color: muted),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: (height - 24) / 2,
          ),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        keyboardType: TextInputType.number,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.vault});
  final Vault vault;
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  static const prompts = ['현재 비밀번호', '새 비밀번호', '새 비밀번호 확인'];
  final fields = List.generate(3, (_) => TextEditingController());
  final focus = List.generate(3, (_) => FocusNode());
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final controller in fields) {
      controller.dispose();
    }
    for (final node in focus) {
      node.dispose();
    }
    super.dispose();
  }

  void invalid(int index, String message) {
    setState(() => error = message);
    focus[index].requestFocus();
    fields[index].selection = TextSelection(
      baseOffset: 0,
      extentOffset: fields[index].text.length,
    );
  }

  Future<void> change() async {
    if (saving) return;
    if (fields[0].text.length != 4) {
      invalid(0, '현재 비밀번호를 확인해 주세요.');
      return;
    }
    if (fields[1].text.length != 4) {
      invalid(1, '숫자 4자리를 입력해 주세요.');
      return;
    }
    if (fields[1].text != fields[2].text) {
      invalid(2, '새 비밀번호와 같아야 해요.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.vault.changePin(fields[0].text, fields[1].text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = e is FormatException ? e.message : '비밀번호를 저장하지 못했어요.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      title: const Text('비밀번호 변경', style: heading),
      scrollable: true,
      contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, prompt) in prompts.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PinField(
                height: 44,
                hintText: prompt,
                controller: fields[index],
                focusNode: focus[index],
                autofocus: index == 0,
                enabled: !saving,
                textInputAction: index == 2
                    ? TextInputAction.done
                    : TextInputAction.next,
                onSubmitted: index == 2 ? (_) => change() : null,
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: hint.copyWith(color: danger)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: saving ? null : change,
          child: Text(saving ? '저장 중…' : '저장'),
        ),
      ],
    ),
  );
}
