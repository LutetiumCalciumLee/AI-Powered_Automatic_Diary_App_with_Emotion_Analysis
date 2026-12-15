import 'package:material_ui/material_ui.dart';

import 'diary.dart';
import 'editor.dart';
import 'illustration.dart';
import 'pages.dart';
import 'style.dart';
import 'vault.dart';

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
  late DateTime selected = diary.demo ? DateTime(2025, 7, 6) : today();
  bool showList = false;
  String query = '';

  Future<void> open(DateTime date) async {
    ScaffoldMessenger.of(context).clearSnackBars();
    final item = diary[date];
    final result = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => item == null
            ? Editor(diary: diary, date: date)
            : Detail(diary: diary, entry: item),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        selected = result;
        showList = false;
        query = '';
      });
    }
  }

  void navigate(bool list) {
    if (showList == list) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() {
      showList = list;
      query = '';
    });
  }

  void shift(int delta) {
    final next = DateTime(selected.year, selected.month + delta, 1);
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
    ScaffoldMessenger.of(context).clearSnackBars();
    final lock = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => Settings(vault: widget.vault, demo: diary.demo),
      ),
    );
    if (mounted && lock == true) widget.onLock();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 800;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              alignment: Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 24 : 16,
                    vertical: wide ? 15 : 8,
                  ),
                  child: Row(
                    children: [
                      const Brand(),
                      const Spacer(),
                      if (wide) ...[
                        TextButton.icon(
                          onPressed: () => navigate(false),
                          style: TextButton.styleFrom(
                            foregroundColor: showList ? muted : violet,
                          ),
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: const Text('기분 달력'),
                        ),
                        const SizedBox(width: 14),
                        TextButton.icon(
                          onPressed: () => navigate(true),
                          style: TextButton.styleFrom(
                            foregroundColor: showList ? violet : muted,
                          ),
                          icon: const Icon(Icons.menu_book_rounded),
                          label: const Text('일기 보기'),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: () => open(today()),
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          label: Text(
                            diary[today()] == null ? '일기 쓰기' : '오늘 일기',
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      IconButton(
                        tooltip: '설정',
                        onPressed: settings,
                        icon: const Icon(Icons.settings_outlined),
                      ),
                      IconButton(
                        tooltip: diary.demo ? '체험 종료' : '일기장 잠그기',
                        onPressed: widget.onLock,
                        icon: Icon(
                          diary.demo
                              ? Icons.logout_rounded
                              : Icons.lock_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: line),
            if (diary.demo)
              Container(
                color: lilac,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 16,
                ),
                child: const Text(
                  '체험 중에는 기록이 이 기기에 저장되지 않아요.',
                  style: TextStyle(fontSize: 13, color: violet),
                  textAlign: TextAlign.center,
                ),
              ),
            Expanded(child: showList ? records() : calendarPage(width)),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              backgroundColor: Colors.white,
              indicatorColor: lilac,
              height: 70,
              selectedIndex: showList ? 2 : 0,
              onDestinationSelected: (index) =>
                  index == 1 ? open(today()) : navigate(index == 2),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: '기분 달력',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.edit_outlined),
                  label: diary[today()] == null ? '일기 쓰기' : '오늘 일기',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.menu_book_rounded),
                  label: '일기 보기',
                ),
              ],
            ),
    );
  }

  Widget calendarPage(double width) {
    final count = diary.entries
        .where(
          (e) => e.date.year == selected.year && e.date.month == selected.month,
        )
        .length;
    final calendar = Panel(
      padding: width < 440 ? 12 : 24,
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '이전 달',
                onPressed: selected.year == 1900 && selected.month == 1
                    ? null
                    : () => shift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  monthLabel(selected),
                  style: heading,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: '다음 달',
                onPressed: selected.year == 9999 && selected.month == 12
                    ? null
                    : () => shift(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          gap,
          Row(
            children: [
              for (final day in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: hint.copyWith(color: day == '일' ? danger : muted),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, box) {
              final start = DateTime(selected.year, selected.month, 1);
              final offset = start.weekday - 1;
              final total = DateTime(selected.year, selected.month + 1, 0).day;
              final size = (box.maxWidth / 7).clamp(43.0, 75.0);
              return Column(
                children: [
                  for (int i = 0; i < offset + total; i += 7)
                    Row(
                      children: [
                        for (int j = 0; j < 7; j++)
                          Expanded(
                            child: SizedBox(
                              height: size,
                              child: i + j < offset || i + j >= offset + total
                                  ? null
                                  : dayButton(
                                      DateTime(
                                        start.year,
                                        start.month,
                                        i + j - offset + 1,
                                      ),
                                      size,
                                    ),
                            ),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
          gap,
          const Divider(height: 1, color: line),
          gap,
          Wrap(
            spacing: 22,
            runSpacing: 8,
            children: [
              for (final mood in Mood.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Face(mood, size: 20),
                    const SizedBox(width: 6),
                    Text(mood.label, style: hint),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [selectedPanel(), gap, weekPanel()],
    );
    return PageBody(
      width: 1060,
      children: [
        Row(
          children: [
            Text(
              '기분 달력',
              style: heading.copyWith(fontSize: width < 450 ? 23 : 27),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text('이달의 기록 $count일', style: hint)),
            OutlinedButton(
              onPressed: () => setState(() => selected = today()),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: line),
                backgroundColor: Colors.white,
              ),
              child: const Text('오늘'),
            ),
          ],
        ),
        gap,
        if (width >= 880)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: calendar),
              const SizedBox(width: 22),
              Expanded(flex: 4, child: side),
            ],
          )
        else ...[
          calendar,
          gap,
          side,
        ],
      ],
    );
  }

  Widget dayButton(DateTime date, double size) {
    final item = diary[date];
    final active = date == selected;
    final current = date == today();
    final action = item == null ? '일기 쓰기' : item.mood.label;
    final tiny = size < 56;
    return Semantics(
      label: '${dateLabel(date)} $action',
      button: true,
      selected: active,
      child: InkWell(
        onTap: () {
          setState(() => selected = date);
          open(date);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: active ? lilac : null,
            borderRadius: BorderRadius.circular(14),
            border: current || active
                ? Border.all(color: active ? violet : line, width: 1.5)
                : null,
          ),
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: active
                          ? violet
                          : date.weekday == 7
                          ? danger
                          : ink,
                      fontWeight: active || current
                          ? FontWeight.w800
                          : FontWeight.w500,
                      fontSize: tiny ? 13 : 15,
                      height: 1.3,
                    ),
                  ),
                  if (item != null) ...[
                    SizedBox(height: tiny ? 1 : 4),
                    Face(item.mood, size: tiny ? 19 : 26),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget selectedPanel() {
    final entry = diary[selected];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(dateLabel(selected), style: label)),
              if (entry != null) Face(entry.mood),
            ],
          ),
          if (entry == null) ...[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: lilac,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const Row(
                children: [
                  Expanded(child: Text('기억하고 싶은 순간이\n있었나요?', style: label)),
                  SizedBox(height: 99, width: 110, child: ReadingBunny()),
                ],
              ),
            ),
          ] else ...[
            gap,
            Text(
              entry.preview,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, height: 1.75),
            ),
          ],
          gap,
          FilledButton.icon(
            onPressed: () => open(selected),
            icon: Icon(
              entry == null ? Icons.edit_outlined : Icons.auto_stories_outlined,
              size: 19,
            ),
            label: Text(entry == null ? '이날 일기 쓰기' : '일기 펼쳐보기'),
          ),
        ],
      ),
    );
  }

  Widget weekPanel() {
    final monday = selected.day - selected.weekday + 1;
    final days = List.generate(
      7,
      (i) => DateTime(selected.year, selected.month, monday + i),
    );
    String short(DateTime date) => '${date.month}월 ${date.day}일';
    return Panel(
      padding: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('한 주의 기분', style: label),
          const SizedBox(height: 4),
          Text('${short(days.first)} – ${short(days.last)}', style: hint),
          gap,
          Row(
            children: [
              for (final d in days)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: d.year < 1900 || d.year > 9999
                        ? null
                        : () => setState(() => selected = d),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: d == selected ? lilac : null,
                      ),
                      child: Column(
                        children: [
                          Text(weekdays[d.weekday - 1], style: hint),
                          const SizedBox(height: 9),
                          FittedBox(
                            child: diary[d] == null
                                ? Container(
                                    width: 26,
                                    height: 26,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: paper,
                                    ),
                                    child: const Text('–', style: hint),
                                  )
                                : Face(diary[d]!.mood, size: 26),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget records() {
    final entries = diary.entries.where((e) => e.matches(query)).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: entries.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('일기 보기', style: heading),
                      const SizedBox(width: 10),
                      Text('${entries.length}편', style: hint),
                    ],
                  ),
                  gap,
                  TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: '날짜, 기분, 일기 내용이나 대화 검색',
                    ),
                  ),
                  gap,
                  if (entries.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          query.trim().isEmpty
                              ? '아직 쓴 일기가 없어요.'
                              : '검색 결과가 없어요.',
                          style: hint,
                        ),
                      ),
                    ),
                ],
              );
            }
            final entry = entries[i - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: line),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  leading: Face(entry.mood, size: 36),
                  title: Text(dateLabel(entry.date), style: label),
                  subtitle: Text(
                    entry.preview,
                    style: hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => open(entry.date),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
