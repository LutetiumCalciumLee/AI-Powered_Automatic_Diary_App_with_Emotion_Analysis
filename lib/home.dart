import 'package:material_ui/material_ui.dart';

import 'calendar.dart';
import 'diary.dart';
import 'editor.dart';
import 'pages.dart';
import 'style.dart';
import 'vault.dart';

enum _Tab {
  home('홈', DiaryGlyph.home),
  list('일기보기', DiaryGlyph.book),
  write('일기쓰기', DiaryGlyph.pencil);

  const _Tab(this.title, this.glyph);
  final String title;
  final DiaryGlyph glyph;
}

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.diary,
    required this.vault,
    required this.onLock,
  });
  final Diary diary;
  final Vault vault;
  final VoidCallback onLock;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Diary get diary => widget.diary;
  late DateTime selected = diary.entries.firstOrNull?.date ?? today();
  DateTime? editing;
  _Tab tab = _Tab.home;
  _Tab returnTab = _Tab.home;
  bool dirty = false;
  bool busy = false;
  bool searching = false;
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (diary.demo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) notify(context, '체험 중에는 기록이 이 기기에 저장되지 않아요.');
      });
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> open(DateTime date) async {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final entry = diary[date];
    if (entry != null) {
      setState(() => selected = date);
      final edit = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => Detail(entry: entry)),
      );
      if (!mounted || edit != true) return;
    }
    await write(date);
  }

  Future<void> write(DateTime date) async {
    if (busy) return;
    if (dirty && editing != date) {
      final discard = await confirm(
        context,
        '다른 일기를 열까요?',
        '작성 중인 내용을 지우고 이 날짜의 일기를 열까요?',
        '열기',
      );
      if (!mounted || !discard) return;
    }
    setState(() {
      if (editing != date) dirty = false;
      editing = date;
      returnTab = tab;
      tab = _Tab.write;
    });
  }

  void finish(DateTime date) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      tab = returnTab;
      editing = null;
      dirty = false;
      busy = false;
      selected = date;
    });
    if (diary[date] != null) open(date);
  }

  void navigate(_Tab next) {
    if (next == tab || busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.of(context).clearSnackBars();
    if (next == _Tab.write) {
      write(editing ?? today());
      return;
    }
    setState(() {
      if (!dirty) editing = null;
      if (next == _Tab.home) {
        searching = false;
        search.clear();
      }
      tab = next;
    });
  }

  void shift(int delta) {
    final next = DateTime(selected.year, selected.month + delta);
    if (next.year < 1900 || next.year > 9999) return;
    final end = DateTime(next.year, next.month + 1, 0).day;
    setState(
      () => selected = DateTime(
        next.year,
        next.month,
        selected.day.clamp(1, end),
      ),
    );
  }

  Future<void> settings() async {
    if (!await showDiarySettings(context, widget.vault, diary.demo) ||
        !mounted) {
      return;
    }
    if (dirty) {
      final discard = await confirm(
        context,
        '작성 중인 일기가 있어요.',
        '저장하지 않은 내용은 사라져요. 계속할까요?',
        diary.demo ? '체험 종료' : '앱 잠그기',
      );
      if (!mounted || !discard) return;
    }
    widget.onLock();
  }

  void toggleSearch() => setState(() {
    searching = !searching;
    if (!searching) search.clear();
  });

  @override
  Widget build(BuildContext context) {
    final isEdit =
        tab == _Tab.write && editing != null && diary[editing!] != null;
    return PopScope(
      canPop: tab == _Tab.home && !dirty,
      onPopInvokedWithResult: (popped, _) {
        if (popped || busy) return;
        if (tab == _Tab.write) {
          navigate(returnTab);
        } else if (tab == _Tab.list && searching) {
          toggleSearch();
        } else if (tab == _Tab.home && dirty) {
          navigate(_Tab.write);
        } else {
          navigate(_Tab.home);
        }
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  DiaryTitle(
                    isEdit ? '일기 수정' : tab.title,
                    action: switch (tab) {
                      _Tab.home => IconButton(
                        tooltip: '설정',
                        onPressed: settings,
                        icon: const DiaryIcon(
                          DiaryGlyph.settings,
                          color: blue,
                          size: 21,
                        ),
                      ),
                      _Tab.list => IconButton(
                        tooltip: searching ? '검색 닫기' : '일기 검색',
                        onPressed: toggleSearch,
                        icon: Icon(
                          searching ? Icons.close : Icons.search,
                          size: 21,
                          color: blue,
                        ),
                      ),
                      _Tab.write => null,
                    },
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: tab.index,
                      children: [
                        MoodCalendar(
                          selected: selected,
                          diary: diary,
                          onOpen: open,
                          onMonth: shift,
                        ),
                        records(),
                        if (editing == null)
                          const SizedBox.shrink()
                        else
                          Editor(
                            key: ValueKey(editing),
                            diary: diary,
                            date: editing!,
                            onDirtyChanged: (value) =>
                                setState(() => dirty = value),
                            onBusyChanged: (value) =>
                                setState(() => busy = value),
                            onFinished: finish,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: Material(
          color: nav,
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 49,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final item in _Tab.values) button(item)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget button(_Tab item) {
    final color = tab == item ? blue : muted;
    return Expanded(
      child: Semantics(
        selected: item == tab,
        button: true,
        child: InkWell(
          onTap: busy ? null : () => navigate(item),
          borderRadius: BorderRadius.circular(9),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 25,
                child: Center(child: DiaryIcon(item.glyph, color: color)),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.title,
                    style: TextStyle(fontSize: 10, color: color),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget records() {
    final items = diary.entries
        .where((item) => !searching || item.matches(search.text))
        .toList();
    return Column(
      children: [
        if (searching)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: search,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '날짜, 기분, 일기 내용, 대화 검색',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(search.clear),
                        tooltip: '검색어 지우기',
                        icon: const Icon(Icons.clear, size: 18),
                      ),
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            itemCount: items.isEmpty ? 1 : items.length,
            itemBuilder: (context, i) {
              if (items.isEmpty) {
                final filtering = search.text.isNotEmpty;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 32, 0, 22),
                      child: Text(
                        filtering ? '검색 결과가 없어요.' : '작성한 일기가 아직 없어요.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, fontSize: 15),
                      ),
                    ),
                    if (!filtering)
                      FilledButton(
                        onPressed: () => navigate(_Tab.write),
                        child: const Text('일기 쓰기'),
                      ),
                  ],
                );
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: EntryCard(
                  entry: items[i],
                  onOpen: () => open(items[i].date),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
