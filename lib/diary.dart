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
    body: '',
    transcript: '야 ㅋㅋ 오늘 롤 ㄱ?\nㅇㅋ 근데 어제 너 또 탑 던졌잖아 ㅋㅋ\n아 ㅅㅂ 그건 정글이 안 와서 그런 거야\n니들 또 싸우냐 ㅋㅋㅋ\n민수는 맨날 변명임 ㅋㅋ 손이 문제야 손이\n입 닥쳐라 진짜 오늘 캐리한다\n그래그래 오늘은 좀 이기자 제발ㅋㅋ\n던지면 진짜 부른다 집으로',
    cards: const {
      '요약': '대화 참여자들은 오늘 리그 오브 레전드 게임을 하기로 했으며, 이전 게임에서의 실수에 대해 언급하며 서로의 플레이 스타일에 대해 논의하고 있다.',
      '상황 설명': '대화 참여자들은 오늘 리그 오브 레전드 게임을 함께 하기로 계획하고 있으며, 이전 게임에서의 실수와 플레이 스타일에 대해 농담 섞인 대화를 나누고 있습니다.',
      '감정 표현': '친구들 간의 유쾌한 농담과 경쟁적인 분위기가 느껴집니다. 게임에 대한 기대감과 함께 서로의 실수에 대해 가볍게 지적하며 웃음을 주고받고 있습니다.',
      '공감과 인정': '게임을 함께 하며 즐거운 시간을 보내려는 모습이 보기 좋습니다. 친구들과의 농담은 게임의 재미를 더해주죠.',
      '따뜻한 위로':
          '게임에서의 작은 실수는 누구에게나 있을 수 있는 일이니 너무 신경 쓰지 마세요. 오늘은 더 좋은 결과가 있을 거예요!',
      '실용적 제안': '게임을 시작하기 전에 팀워크를 다지는 대화를 나누거나, 각자의 역할을 명확히 정해보는 것도 승리에 도움이 될 수 있습니다.',
    },
  ),
], null);
