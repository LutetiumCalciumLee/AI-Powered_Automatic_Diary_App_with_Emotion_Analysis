import 'package:diairy/diary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 1, 3);
  final entry = Entry(
    date: day,
    mood: Mood.good,
    body: '눈이 내렸다.',
    transcript: '만나서 눈사람 만들자',
  );
  test('저장하고 다시 연 일기는 기분, 날짜, 본문, 대화로 찾는다', () async {
    late String data;
    final diary = Diary([], (json) async {
      data = json;
    });
    await diary.save(entry);
    final restored = Diary.decode(data, (_) async {});
    for (final term in ['좋음', '2026-01-03', '눈이', '눈사람', '1월 3일']) {
      expect(restored[day]!.matches(term), isTrue);
    }
    expect(restored[day]!.matches('없는 말'), isFalse);
    await expectLater(diary.save(entry), throwsFormatException);
    await expectLater(
      diary.save(Entry(date: today(), mood: Mood.bad, body: ' ')),
      throwsFormatException,
    );
    final next = DateTime(2026, 1, 4);
    await diary.save(
      Entry(date: next, mood: Mood.bad, body: '잠이 안 왔다.'),
      replaces: day,
    );
    expect(diary[day], isNull);
    expect(diary[next]!.mood, Mood.bad);
    await diary.remove(next);
    expect(data, '[]');
  });
  test('저장 실패와 중복 날짜로 기존 일기를 잃지 않는다', () async {
    final diary = Diary([entry], (_) => Future.error(StateError('full')));
    await expectLater(diary.remove(day), throwsStateError);
    expect(diary[day], entry);
    final sample = demoDiary();
    await expectLater(
      sample.save(sample.entries.last, replaces: sample.entries.first.date),
      throwsFormatException,
    );
    expect(sample.entries, hasLength(6));
    await sample.remove(sample.entries.last.date);
    expect(demoDiary().entries, hasLength(6));
  });
}
