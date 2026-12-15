import 'dart:convert';

enum Mood {
  good('좋음'),
  neutral('평범함'),
  bad('나쁨');

  const Mood(this.label);
  final String label;
}

const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
DateTime today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

String dateKey(DateTime date) => date.toIso8601String().split('T').first;
String monthLabel(DateTime date) => '${date.year}년 ${date.month}월';
String dateLabel(DateTime date) =>
    '${monthLabel(date)} ${date.day}일 ${weekdays[date.weekday - 1]}요일';

class Entry {
  const Entry({
    required this.date,
    required this.mood,
    required this.body,
    this.transcript = '',
    this.cards = const {},
  });

  final DateTime date;
  final Mood mood;
  final String body;
  final String transcript;
  final Map<String, String> cards;

  String get preview => body.isNotEmpty ? body : transcript;
  bool matches(String input) {
    final query = input.trim().toLowerCase();
    return [
      dateKey(date),
      dateLabel(date),
      mood.label,
      body,
      transcript,
      ...cards.values,
    ].any((text) => text.toLowerCase().contains(query));
  }

  Map<String, Object> toJson() => {
    'date': dateKey(date),
    'mood': mood.name,
    'body': body,
    'transcript': transcript,
    if (cards.isNotEmpty) 'cards': cards,
  };

  factory Entry.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['date'] as String);
    if (json['date'] != dateKey(date)) throw const FormatException('일기 날짜 오류');
    return Entry(
      date: date,
      mood: Mood.values.byName(json['mood'] as String),
      body: json['body'] as String,
      transcript: json['transcript'] as String,
      cards: Map<String, String>.from(json['cards'] ?? {}),
    );
  }
}

typedef SaveDiary = Future<void> Function(String encoded);

class Diary {
  Diary(List<Entry> entries, this._persist)
    : _byDay = {for (final item in entries) item.date: item} {
    if (entries.length != _byDay.length) {
      throw const FormatException('날짜가 중복된 일기가 있어요.');
    }
  }

  factory Diary.decode(String data, SaveDiary persist) {
    try {
      final items = jsonDecode(data) as List;
      return Diary(items.map((item) => Entry.fromJson(item)).toList(), persist);
    } catch (_) {
      throw const FormatException('저장된 일기 형식을 확인할 수 없어요.');
    }
  }

  final SaveDiary? _persist;
  bool get demo => _persist == null;
  Map<DateTime, Entry> _byDay;
  Entry? operator [](DateTime day) => _byDay[day];
  List<Entry> get entries =>
      _byDay.values.toList()..sort((a, b) => b.date.compareTo(a.date));

  Future<void> save(Entry item, {DateTime? replaces}) async {
    if (item.body.trim().isEmpty && item.transcript.trim().isEmpty) {
      throw const FormatException('일기를 적거나 카카오톡 대화를 가져와 주세요.');
    }
    if (item.date != replaces && _byDay.containsKey(item.date)) {
      throw const FormatException('이 날짜에 이미 일기가 있어요. 다른 날짜를 골라 주세요.');
    }
    final next = Map.of(_byDay);
    if (replaces != null) next.remove(replaces);
    next[item.date] = item;
    await _commit(next);
  }

  Future<void> remove(DateTime date) => _commit(Map.of(_byDay)..remove(date));

  Future<void> _commit(Map<DateTime, Entry> next) async {
    await _persist?.call(jsonEncode(next.values.toList()));
    _byDay = next;
  }
}

// The sample notebook lives only for the current demo session.
Diary demoDiary() => Diary([
  Entry(
    date: DateTime(2025, 7, 1),
    mood: Mood.neutral,
    body: '퇴근하고 동네를 한 바퀴 걸었다. 조용한 저녁이었다.',
  ),
  Entry(
    date: DateTime(2025, 7, 2),
    mood: Mood.good,
    body: '오랜만에 친구와 점심을 먹었다. 별일 없는 이야기를 하다가 한참 웃었다.',
  ),
  Entry(
    date: DateTime(2025, 7, 3),
    mood: Mood.bad,
    body: '계획대로 풀리지 않아 답답했다. 잠깐 쉬면서 내일 할 일을 정리했다.',
  ),
  Entry(
    date: DateTime(2025, 7, 4),
    mood: Mood.neutral,
    body: '미뤄 둔 집안일을 마치고 책을 조금 읽었다.',
  ),
  Entry(
    date: DateTime(2025, 7, 5),
    mood: Mood.good,
    body: '좋아하는 음악을 틀고 여유 있게 아침을 보냈다.',
  ),
  Entry(
    date: DateTime(2025, 7, 6),
    mood: Mood.good,
    body: '친구들과 저녁에 같이 게임을 하기로 했다. 어제 실수한 얘기가 또 나와서 한참 웃었다. 오늘은 다 같이 이기면 좋겠다.',
    transcript: '[수현] [오후 4:10] 오늘도 같이 게임할래?\n[나] [오후 4:11] 좋아! 어제는 내가 실수했잖아 ㅋㅋ\n[수현] [오후 4:12] 오늘은 같이 이겨보자\n[나] [오후 4:13] 저녁에 만나!',
    cards: const {
      '요약': '친구와 저녁에 다시 게임을 하기로 했어요.',
      '상황 설명': '어제의 실수를 웃으며 돌아보고 오늘의 작전을 이야기했어요.',
      '감정 표현': '함께할 시간을 기다리는 설렘이 묻어나요.',
      '공감과 인정': '실수를 편하게 나눌 수 있는 친구가 곁에 있네요.',
      '따뜻한 위로': '어제의 작은 실수도 오늘은 함께 웃을 수 있는 추억이 됐어요.',
      '실용적 제안': '오늘 가장 재미있었던 장면을 한 줄 남겨 보면 어떨까요?',
    },
  ),
], null);
