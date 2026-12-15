import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import 'chat.dart';
import 'diary.dart';
import 'draft.dart';
import 'ollama.dart';
import 'pages.dart' show showTranscript;
import 'style.dart';

class Editor extends StatefulWidget {
  const Editor({super.key, required this.diary, required this.date});
  final Diary diary;
  final DateTime date;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final original = widget.diary[widget.date];
  late final body = TextEditingController(text: original?.body);
  late Mood mood = original?.mood ?? Mood.neutral;
  late String transcript = original?.transcript ?? '';
  late DateTime date = widget.date;
  bool saving = false;
  bool generating = false;
  String? previousBody;
  bool get busy => saving || generating;

  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  bool get dirty =>
      date != widget.date ||
      mood != (original?.mood ?? Mood.neutral) ||
      transcript != (original?.transcript ?? '') ||
      body.text != (original?.body ?? '');

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && picked != null) setState(() => date = picked);
  }

  Future<void> importChat() async {
    try {
      const group = XTypeGroup(
        label: '카카오톡 텍스트',
        extensions: ['txt'],
        mimeTypes: ['text/plain'],
        uniformTypeIdentifiers: ['public.plain-text'],
      );
      final file = await openFile(acceptedTypeGroups: [group]);
      if (file == null) return;
      if (!file.name.toLowerCase().endsWith('.txt')) {
        throw const FormatException('카카오톡에서 내보낸 .txt 파일을 골라 주세요.');
      }
      if (await file.length() > maxFileBytes) {
        throw const FormatException('2MB 이하의 대화 파일을 골라 주세요.');
      }
      final chat = decodeChat(await file.readAsBytes());
      if (!mounted) return;
      final suggestion = chat.suggestedDate;
      final useDate =
          original == null &&
          suggestion != null &&
          date != suggestion &&
          widget.diary[suggestion] == null;
      final message = useDate
          ? '대화의 마지막 날짜인 ${dateLabel(suggestion)}로 일기 날짜를 바꿀까요?'
          : '여러 날의 대화가 있으면 파일 전체가 이 일기에 첨부돼요.';
      final option = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            transcript.isEmpty ? '카톡 대화 가져오기' : '첨부한 대화 바꾸기',
            style: heading,
          ),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                String.fromCharCodes(chat.text.runes.take(512)),
                style: hint,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
              ),
              gap,
              Text(message),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            if (useDate)
              TextButton(
                onPressed: () => Navigator.pop(context, 1),
                child: const Text('기존 날짜 유지'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 2),
              child: Text(useDate ? '날짜 변경 후 첨부' : '첨부'),
            ),
          ],
        ),
      );
      if (mounted && option != null) {
        setState(() {
          transcript = chat.text;
          if (useDate && option == 2) date = suggestion;
        });
      }
    } catch (e) {
      if (mounted) {
        notify(
          context,
          e is FormatException ? e.message : '파일을 열 수 없어요. 다른 파일을 선택해 주세요.',
        );
      }
    }
  }

  Future<void> draft(bool ai) async {
    if (body.text.trim().isEmpty && transcript.isEmpty) {
      notify(context, '메모를 적거나 카톡 대화를 가져와 주세요.');
      return;
    }
    if (ai) {
      final ok = await confirm(
        context,
        '로컬 AI로 일기를 쓸까요?',
        '현재 기분과 메모, 대화의 마지막 부분을 각각 최대 6,000자까지 이 기기의 Ollama로 보내요.\n\n127.0.0.1:11434에서 ministral-3:8b 모델을 실행할 수 있어야 해요.',
        'AI로 쓰기',
      );
      if (!mounted || !ok) return;
    }
    setState(() => generating = true);
    try {
      final text = ai
          ? await ollamaDraft(
              transcript: transcript,
              notes: body.text,
              moodLabel: mood.label,
            )
          : offlineDraft(
              transcript: transcript,
              notes: body.text,
              moodLabel: mood.label,
            );
      if (!mounted) return;
      setState(() => generating = false);
      final apply = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(ai ? 'AI 일기 초안' : '자동 일기 초안', style: heading),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                text,
                style: const TextStyle(fontSize: 16, height: 1.7),
              ),
              gap,
              const Text(
                '사실과 다른 내용은 없는지 살펴보세요. 적용하면 현재 본문을 이 초안으로 바꿔요.',
                style: hint,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('본문에 적용'),
            ),
          ],
        ),
      );
      if (mounted && apply == true) {
        setState(() {
          previousBody = body.text;
          body.text = text;
        });
      }
    } catch (e) {
      if (mounted) {
        notify(context, e is FormatException ? e.message : '초안을 만들지 못했어요.');
      }
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  Future<void> submit({bool remove = false}) async {
    if (remove &&
        !await confirm(
          context,
          '이 일기를 삭제할까요?',
          '첨부한 대화도 함께 사라져요.',
          '삭제',
          destructive: true,
        )) {
      return;
    }
    if (!mounted || busy) return;
    setState(() => saving = true);
    try {
      if (remove) {
        await widget.diary.remove(widget.date);
      } else {
        final keepCards =
            original != null &&
            original!.body == body.text.trim() &&
            original!.transcript == transcript &&
            original!.mood == mood;
        await widget.diary.save(
          Entry(
            date: date,
            mood: mood,
            body: body.text.trim(),
            transcript: transcript,
            cards: keepCards ? original!.cards : const {},
          ),
          replaces: original?.date,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      notify(
        context,
        remove
            ? '일기를 삭제했어요.'
            : widget.diary.demo
            ? '체험 일기장에만 반영했어요.'
            : '일기를 저장했어요.',
      );
      Navigator.pop(context, remove ? widget.date : date);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        notify(
          context,
          e is FormatException ? e.message : '저장할 수 없어요. 저장 공간을 확인해 주세요.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<DateTime>(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop || saving) return;
      final leave =
          !dirty ||
          await confirm(
            context,
            '일기 쓰기를 그만둘까요?',
            '저장하지 않은 내용은 사라져요.',
            '나가기',
            destructive: true,
          );
      if (leave && context.mounted) Navigator.pop(context);
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(original == null ? '일기 쓰기' : '일기 수정'),
        actions: [
          TextButton(onPressed: busy ? null : submit, child: const Text('저장')),
          const SizedBox(width: 8),
        ],
      ),
      body: PageBody(
        children: [
          if (widget.diary.demo) ...[
            const Text('체험 중 쓴 일기는 체험을 마치면 사라져요.', style: hint),
            gap,
          ],
          Panel(
            padding: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: busy ? null : pickDate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 19,
                          color: violet,
                        ),
                        const SizedBox(width: 9),
                        Expanded(child: Text(dateLabel(date), style: label)),
                        const Icon(Icons.expand_more_rounded, color: muted),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 32, color: line),
                const Text('오늘의 기분', style: label),
                gap,
                Row(
                  children: [
                    for (final choice in Mood.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Semantics(
                            selected: choice == mood,
                            button: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: busy
                                  ? null
                                  : () => setState(() => mood = choice),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: mood == choice
                                      ? choice.color.withValues(alpha: 0.22)
                                      : paper,
                                  border: Border.all(
                                    color: mood == choice
                                        ? choice.color
                                        : Colors.transparent,
                                    width: 1.6,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Face(choice, size: 32),
                                    const SizedBox(height: 6),
                                    Text(
                                      choice.label,
                                      style: label.copyWith(fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          gap,
          TextField(
            controller: body,
            onChanged: (_) {
              if (previousBody != null) setState(() => previousBody = null);
            },
            minLines: 6,
            maxLines: 14,
            maxLength: 12000,
            readOnly: busy,
            style: const TextStyle(height: 1.7, fontSize: 16),
            decoration: const InputDecoration(
              hintText: '지금 떠오르는 생각이나 오늘 있었던 일을 적어 보세요.',
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 5,
            children: [
              if (previousBody != null)
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          body.text = previousBody!;
                          previousBody = null;
                        }),
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: const Text('초안 적용 취소'),
                ),
              OutlinedButton.icon(
                onPressed: busy ? null : importChat,
                icon: const Icon(Icons.attach_file_rounded, size: 18),
                label: Text(transcript.isEmpty ? '카톡 대화 가져오기' : '대화 바꾸기'),
              ),
              if (transcript.isNotEmpty) ...[
                TextButton(
                  onPressed: () => showTranscript(context, transcript),
                  child: const Text('원문 보기'),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => transcript = ''),
                  child: const Text('첨부 제거', style: TextStyle(color: danger)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            transcript.isEmpty
                ? '카카오톡에서 내보낸 .txt 파일을 첨부할 수 있어요. (최대 2 MiB)'
                : '대화 원문이 일기와 함께 저장돼요.',
            style: hint,
          ),
          gap,
          Panel(
            color: lilac,
            padding: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: violet, size: 20),
                    SizedBox(width: 8),
                    Text('자동 일기', style: label),
                  ],
                ),
                const SizedBox(height: 7),
                const Text(
                  '메모와 대화에서 핵심 문장을 골라 초안을 만들어요. Ollama를 사용하면 AI가 일기 문장으로 써 줘요.',
                  style: hint,
                ),
                gap,
                if (generating) ...[
                  const LinearProgressIndicator(),
                  gap,
                  const Text('초안을 작성하고 있어요…', style: hint),
                ] else
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: saving ? null : () => draft(false),
                        child: const Text('자동 초안 만들기'),
                      ),
                      TextButton.icon(
                        onPressed: saving ? null : () => draft(true),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                        label: const Text('AI로 쓰기'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          gap,
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(saving ? '저장 중…' : '일기 저장'),
          ),
          if (original != null)
            TextButton(
              onPressed: busy ? null : () => submit(remove: true),
              child: const Text('일기 삭제', style: TextStyle(color: danger)),
            ),
        ],
      ),
    ),
  );
}
