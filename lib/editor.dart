import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import 'chat.dart';
import 'diary.dart';
import 'draft.dart';
import 'ollama.dart';
import 'pages.dart' show showTranscript, transcriptPreview;
import 'style.dart';

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.diary,
    required this.date,
    required this.onFinished,
    required this.onDirtyChanged,
    required this.onBusyChanged,
  });
  final Diary diary;
  final DateTime date;
  final ValueChanged<DateTime> onFinished;
  final ValueChanged<bool> onDirtyChanged;
  final ValueChanged<bool> onBusyChanged;
  @override
  State<Editor> createState() => _EditorState();
}

enum _Task { importing, drafting, saving }

class _EditorState extends State<Editor> {
  late final original = widget.diary[widget.date];
  late final body = TextEditingController(text: original?.body);
  late Mood mood = original?.mood ?? Mood.good;
  late String transcript = original?.transcript ?? '';
  late DateTime date = widget.date;
  _Task? task;
  bool reportedDirty = false;
  String? previousBody;
  bool get busy => task != null;

  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  bool get dirty =>
      date != widget.date ||
      mood != (original?.mood ?? Mood.good) ||
      transcript != (original?.transcript ?? '') ||
      body.text != (original?.body ?? '');

  void change(VoidCallback update) {
    setState(update);
    final changed = dirty;
    if (changed != reportedDirty) {
      reportedDirty = changed;
      widget.onDirtyChanged(changed);
    }
  }

  void setTask(_Task? next) {
    if (!mounted || task == next) return;
    setState(() => task = next);
    widget.onBusyChanged(busy);
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && picked != null) change(() => date = picked);
  }

  Future<void> importChat() async {
    FocusScope.of(context).unfocus();
    setTask(_Task.importing);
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
        change(() {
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
    } finally {
      setTask(null);
    }
  }

  Future<void> draft(bool ai) async {
    FocusScope.of(context).unfocus();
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
    setTask(_Task.drafting);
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
      setTask(null);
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
        change(() {
          previousBody = body.text;
          body.text = text;
        });
      }
    } catch (e) {
      if (mounted) {
        notify(context, e is FormatException ? e.message : '초안을 만들지 못했어요.');
      }
    } finally {
      setTask(null);
    }
  }

  Future<void> submit({bool remove = false}) async {
    FocusScope.of(context).unfocus();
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
    setTask(_Task.saving);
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
    } catch (e) {
      if (mounted) {
        notify(
          context,
          e is FormatException ? e.message : '저장할 수 없어요. 저장 공간을 확인해 주세요.',
        );
      }
      return;
    } finally {
      setTask(null);
    }
    widget.onFinished(remove ? widget.date : date);
  }

  Widget section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(header: true, child: Text(title, style: label)),
  );

  Widget action(
    String title,
    VoidCallback onPressed, {
    Color background = field,
    Color foreground = blue,
    double height = 46,
  }) => FilledButton(
    onPressed: busy ? null : onPressed,
    style: FilledButton.styleFrom(
      minimumSize: Size(0, height),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: background,
      foregroundColor: foreground,
    ),
    child: Text(title, textAlign: TextAlign.center),
  );

  Widget moodButton(Mood choice) {
    final checked = choice == mood;
    return Expanded(
      child: Semantics(
        checked: checked,
        inMutuallyExclusiveGroup: true,
        child: FilledButton(
          onPressed: busy ? null : () => change(() => mood = choice),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 46),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.zero,
            textStyle: const TextStyle(
              fontFamily: 'Noto Sans KR',
              fontFamilyFallback: ['Diary Emoji'],
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            backgroundColor: checked ? choice.background : field,
            foregroundColor: ink,
            side: BorderSide(color: checked ? choice.foreground : line),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              ExcludeSemantics(child: Text(choice.emoji)),
              Text(choice.label),
            ],
          ),
        ),
      ),
    );
  }

  Widget attachment() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (transcript.isNotEmpty) ...[
        section('첨부한 카톡 대화'),
        Material(
          color: card,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            label: '원문 보기',
            child: InkWell(
              onTap: busy ? null : () => showTranscript(context, transcript),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Text(
                  transcriptPreview(transcript),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.6, color: ink),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
      Row(
        children: [
          Expanded(child: action('카톡 대화 가져오기', importChat)),
          if (transcript.isNotEmpty) ...[
            const SizedBox(width: 8),
            action(
              '첨부 제거',
              () => change(() => transcript = ''),
              foreground: danger,
              background: paper,
            ),
          ],
        ],
      ),
      if (transcript.isEmpty) ...[
        const SizedBox(height: 6),
        const Text('카카오톡에서 내보낸 .txt 파일을 선택하세요.', style: hint),
      ],
    ],
  );

  Widget link(String text, VoidCallback onPressed) => TextButton(
    onPressed: busy ? null : onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(32, 30),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      foregroundColor: blue,
    ),
    child: Text(text, style: const TextStyle(fontSize: 13)),
  );

  Widget bodyHeading() => Wrap(
    alignment: WrapAlignment.spaceBetween,
    children: [
      section(transcript.isEmpty ? '일기 내용' : '일기 내용 (선택)'),
      if (task == _Task.drafting)
        const Text('초안을 작성하고 있어요…', style: hint)
      else if (body.text.trim().isNotEmpty || transcript.isNotEmpty)
        Wrap(
          children: [
            link('자동 초안 만들기', () => draft(false)),
            link('AI로 쓰기', () => draft(true)),
          ],
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    const space = SizedBox(height: 20);
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section('일기 날짜'),
          Semantics(hint: '날짜 선택', child: action(shortDate(date), pickDate)),
          space,
          attachment(),
          space,
          section('오늘의 기분'),
          Row(
            spacing: 8,
            children: [for (final choice in Mood.values) moodButton(choice)],
          ),
          space,
          bodyHeading(),
          if (task == _Task.drafting) const LinearProgressIndicator(),
          TextField(
            controller: body,
            onChanged: (_) => change(() => previousBody = null),
            minLines: 6,
            maxLines: null,
            maxLength: 12000,
            textCapitalization: TextCapitalization.sentences,
            readOnly: busy,
            style: const TextStyle(height: 1.4, fontSize: 15, color: ink),
            decoration: const InputDecoration(
              hintText: '오늘 있었던 일을 적어 주세요.',
              hintStyle: TextStyle(fontSize: 15, color: muted),
              counterText: '',
            ),
          ),
          if (previousBody != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy
                    ? null
                    : () => change(() {
                        body.text = previousBody!;
                        previousBody = null;
                      }),
                child: const Text('초안 적용 취소'),
              ),
            ),
          const SizedBox(height: 18),
          action(
            task == _Task.saving ? '저장 중…' : '저장',
            submit,
            foreground: paper,
            background: blue,
            height: 48,
          ),
          if (original != null) ...[
            const SizedBox(height: 6),
            action(
              '삭제',
              () => submit(remove: true),
              foreground: danger,
              background: paper,
              height: 48,
            ),
          ],
        ],
      ),
    );
  }
}
