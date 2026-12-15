import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'diary.dart';
import 'editor.dart';
import 'style.dart';
import 'vault.dart';

Future<void> showTranscript(BuildContext context, String text) =>
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('카톡 원본')),
          body: PageBody(
            children: [
              Panel(
                child: SelectableText(
                  text,
                  style: const TextStyle(height: 1.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );

class Detail extends StatelessWidget {
  const Detail({super.key, required this.diary, required this.entry});
  final Diary diary;
  final Entry entry;

  @override
  Widget build(BuildContext context) {
    Future<void> edit() async {
      final result = await Navigator.push<DateTime>(
        context,
        MaterialPageRoute(
          builder: (_) => Editor(diary: diary, date: entry.date),
        ),
      );
      if (context.mounted && result != null) Navigator.pop(context, result);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('나의 일기'),
        actions: [
          TextButton(onPressed: edit, child: const Text('수정')),
          const SizedBox(width: 10),
        ],
      ),
      body: PageBody(
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Face(entry.mood, size: 32),
                    Text(entry.mood.label, style: label),
                    Text(dateLabel(entry.date), style: hint),
                  ],
                ),
                const Divider(height: 38, color: line),
                SelectableText(
                  entry.body.isEmpty ? '카카오톡 대화를 첨부했어요.' : entry.body,
                  style: const TextStyle(fontSize: 17, height: 1.95),
                ),
                if (entry.transcript.isNotEmpty) ...[
                  gap,
                  OutlinedButton.icon(
                    onPressed: () => showTranscript(context, entry.transcript),
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                    ),
                    label: const Text('카톡 원본'),
                  ),
                ],
              ],
            ),
          ),
          if (entry.cards.isNotEmpty) ...[
            const SizedBox(height: 26),
            const Text('분석 카드 예시', style: heading),
            gap,
            for (final card in entry.cards.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.key, style: label.copyWith(color: violet)),
                      const SizedBox(height: 8),
                      Text(card.value, style: const TextStyle(height: 1.65)),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class Settings extends StatefulWidget {
  const Settings({super.key, required this.vault, required this.demo});
  final Vault vault;
  final bool demo;
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  final fields = List.generate(3, (_) => TextEditingController());
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> change() async {
    if (fields[1].text != fields[2].text) {
      setState(() => error = '새 비밀번호가 일치하지 않아요.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.vault.changePin(fields[0].text, fields[1].text);
      if (mounted) {
        for (final field in fields) {
          field.clear();
        }
        notify(context, '비밀번호를 변경했어요.');
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              error = e is FormatException ? e.message : '비밀번호 변경을 저장하지 못했어요.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('설정')),
    body: PageBody(
      width: 520,
      children: [
        if (!widget.demo) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('비밀번호 변경', style: heading),
                gap,
                for (final (i, name) in const [
                  '현재 비밀번호',
                  '새 비밀번호',
                  '새 비밀번호 확인',
                ].indexed) ...[
                  TextField(
                    controller: fields[i],
                    obscureText: true,
                    enabled: !saving,
                    decoration: InputDecoration(
                      labelText: name,
                      hintText: '숫자 4자리',
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    keyboardType: TextInputType.number,
                    textInputAction: i == 2
                        ? TextInputAction.done
                        : TextInputAction.next,
                  ),
                  gap,
                ],
                if (error != null)
                  Text(error!, style: hint.copyWith(color: danger)),
                FilledButton(
                  onPressed: saving ? null : change,
                  child: Text(saving ? '저장 중…' : '변경 저장'),
                ),
              ],
            ),
          ),
          gap,
        ],
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.demo ? '예시 일기장' : '내 기록 보관', style: label),
              const SizedBox(height: 8),
              Text(
                widget.demo ? '체험을 마치면 여기에서 작성하거나 수정한 내용이 사라져요.' : '일기와 대화는 비밀번호로 암호화해 이 기기에만 보관해요. 비밀번호를 잊거나 앱 또는 브라우저 데이터를 지우면 기록을 복구할 수 없어요.',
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
              TextButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'diAIry',
                ),
                child: const Text('오픈소스 라이선스'),
              ),
            ],
          ),
        ),
        gap,
        FilledButton.icon(
          onPressed: saving ? null : () => Navigator.pop(context, true),
          icon: const Icon(Icons.lock_outline_rounded),
          label: Text(widget.demo ? '체험 종료' : '일기장 잠그기'),
        ),
      ],
    ),
  );
}
