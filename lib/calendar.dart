import 'package:material_ui/material_ui.dart';

import 'diary.dart';
import 'style.dart';

class MoodCalendar extends StatelessWidget {
  const MoodCalendar({
    super.key,
    required this.selected,
    required this.diary,
    required this.onOpen,
    required this.onMonth,
  });

  final DateTime selected;
  final Diary diary;
  final ValueChanged<DateTime> onOpen;
  final ValueChanged<int> onMonth;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(selected.year, selected.month);
    final offset = first.weekday - 1;
    final length = DateTime(first.year, first.month + 1, 0).day;
    final rows = (offset + length + 6) ~/ 7;
    final monday = selected.day - selected.weekday + 1;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 24),
            child: Material(
              color: paper,
              elevation: 4,
              surfaceTintColor: Colors.transparent,
              shadowColor: const Color(0x85000000),
              borderRadius: BorderRadius.circular(11),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ColoredBox(
                    color: blue,
                    child: SizedBox(
                      height: 66,
                      child: Row(
                        children: [
                          const SizedBox(width: 7),
                          monthButton(-1),
                          Expanded(
                            child: Text(
                              monthLabel(first),
                              textAlign: TextAlign.center,
                              style: heading.copyWith(color: paper),
                            ),
                          ),
                          monthButton(1),
                          const SizedBox(width: 7),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(13, 8, 13, 14),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 40,
                          child: Row(
                            children: [
                              for (final day in weekdays)
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      day,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        for (int row = 0; row < rows; row++)
                          Row(
                            children: [
                              for (int col = 0; col < 7; col++)
                                Expanded(
                                  child: dateCell(
                                    first,
                                    row * 7 + col - offset + 1,
                                    length,
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 13),
            child: Container(
              constraints: const BoxConstraints(minHeight: 224),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(11),
              ),
              padding: const EdgeInsets.fromLTRB(13, 15, 13, 13),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('일주일간 기분 변화', style: heading),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10, top: 2),
                    child: Row(
                      children: [
                        for (int i = 0; i < 7; i++)
                          Expanded(
                            child: weekday(
                              i,
                              diary[DateTime(
                                    selected.year,
                                    selected.month,
                                    monday + i,
                                  )]
                                  ?.mood,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 31),
                    child: Row(
                      children: [
                        for (final mood in Mood.values)
                          Expanded(
                            child: Text(
                              '${mood.emoji} ${mood.label}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                color: mood.foreground,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget monthButton(int delta) => SizedBox(
    width: 52,
    height: 66,
    child: IconButton(
      padding: EdgeInsets.zero,
      onPressed: () => onMonth(delta),
      tooltip: delta < 0 ? '이전 달' : '다음 달',
      icon: DiaryIcon(
        delta < 0 ? DiaryGlyph.back : DiaryGlyph.forward,
        size: 20,
        color: paper,
      ),
    ),
  );

  Widget dateCell(DateTime first, int day, int length) {
    if (day < 1 || day > length) return const SizedBox(height: 38);
    final date = DateTime(first.year, first.month, day);
    final mood = diary[date]?.mood;
    final active = date == selected;
    final corners = BorderRadius.circular(7);
    return Semantics(
      label: '${date.month}월 $day일, ${mood?.label ?? "일기 쓰기"}',
      selected: active,
      button: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(2, 0, 2, 4),
        height: 34,
        child: Ink(
          decoration: BoxDecoration(
            color: active ? blue : mood?.background,
            borderRadius: corners,
            border: active || mood == null
                ? null
                : Border.all(color: mood.foreground),
          ),
          child: InkWell(
            borderRadius: corners,
            onTap: () => onOpen(date),
            child: Center(
              child: ExcludeSemantics(
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    color: active ? paper : mood?.foreground ?? ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget weekday(int i, Mood? mood) => Semantics(
    label: '${weekdays[i]}요일, ${mood?.label ?? "기록 없음"}',
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: paper,
            border: Border.all(color: const Color(0xffdedee5)),
          ),
          child: Text(
            mood?.emoji ?? '–',
            style: const TextStyle(fontSize: 18, color: muted, height: 1),
          ),
        ),
        const SizedBox(height: 6),
        Text(weekdays[i], style: const TextStyle(fontSize: 11)),
      ],
    ),
  );
}
