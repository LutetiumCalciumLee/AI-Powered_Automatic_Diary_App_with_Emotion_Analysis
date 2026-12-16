import 'dart:convert';
import 'dart:math';

import 'chat.dart';

/// An extractive draft. Quotes stay distinct from the writer's own notes,
/// since an exported chat doesn't reliably identify the diary's author.
String offlineDraft({
  required String transcript,
  required String notes,
  required String moodLabel,
}) {
  if (transcript.length > 200000 || notes.length > 200000) {
    throw const FormatException('대화와 메모를 각각 20만 자 이하로 나누어 주세요.');
  }
  final thoughts = _representative(_sentences(notes));
  final quotes = _representative(_sentences(transcript, chat: true));
  if (thoughts.isEmpty && quotes.isEmpty) {
    throw const FormatException('초안에 담을 대화가 없어요. 기억에 남는 일을 한 줄 적어 주세요.');
  }

  final mood = switch (moodLabel) {
    '좋음' => '오늘은 기분이 좋았다.',
    '평범함' => '오늘 기분은 평소와 비슷했다.',
    '나쁨' => '오늘은 기분이 좋지 않았다.',
    _ => '',
  };
  final paragraphs = <String>[];
  if (thoughts.isNotEmpty) {
    if (thoughts.every(_complete.hasMatch)) {
      paragraphs.add(thoughts.join(' '));
    } else {
      final memo = thoughts.map((text) => '‘$text’').join(', ');
      paragraphs.add('오늘을 이렇게 기억하고 싶다. $memo');
    }
  }
  if (quotes.length == 1) {
    paragraphs.add('대화를 돌아보니 “${quotes.single}”라는 말이 눈에 들어왔다.');
  } else if (quotes.isNotEmpty) {
    final words = quotes.map((text) => '“$text”').join('\n');
    paragraphs.add('주고받은 말 가운데 두 마디를 옮겨 적는다.\n$words');
  }
  if (mood.isNotEmpty && !thoughts.contains(mood)) paragraphs.add(mood);
  return paragraphs.join('\n\n');
}

final _complete = RegExp(r'[.!?…。！？]$');
final _spaces = RegExp(r'\s+');
final _boundary = RegExp(r'[.!?。！？]\s+');
final _sender = RegExp(
  r'^(?:\[.{1,100}?\]\s*\[(?:오전|오후)?\s*\d{1,2}:\d\d(?::\d\d)?\]'
  r'|,\s*[^:]{1,100}:|[│|][^│|]{1,100}[│|]|[^:\s]{1,24}\s*: )\s*',
);
final _metadata = RegExp(
  r'^(?:저장한 날짜\s*:|.{0,120}카카오톡 대화$|.{0,120}님이 (?:들어왔|나갔)습니다'
  r'|\d{4}[-./년] ?\d{1,2}[-./월] ?\d{1,2}[.일]?(?: [월화수목금토일]요일)?$'
  r'|삭제된 메시지입니다|(?:사진(?: \d+장)?|동영상|이모티콘|음성메시지)$|파일\s*:)',
);
final _filler = RegExp(
  r'^(?:응+|넵+|네+|어+|알겠어|오케이|그래|ok)[\s.!~ㅋㅎ]*$',
  caseSensitive: false,
);
final _letter = RegExp(r'[가-힣a-zA-Z一-龥ぁ-ヿ]');
final _link = RegExp(r'https?://|www\.', caseSensitive: false);

Iterable<String> _sentences(String text, {bool chat = false}) sync* {
  for (var line in LineSplitter.split(text)) {
    line = line.trim().replaceAll(_spaces, ' ');
    if (line.isEmpty) continue;
    if (chat) {
      line = stripChatTimestamp(line).trimLeft();
      if (line.isEmpty || _metadata.hasMatch(line)) continue;
      line = line.replaceFirst(_sender, '');
      if (_metadata.hasMatch(line) || _link.hasMatch(line)) continue;
    }
    var start = 0;
    for (final end in [
      ..._boundary.allMatches(line).map((m) => m.end),
      line.length,
    ]) {
      final part = line.substring(start, end).trim();
      start = end;
      if (!_letter.hasMatch(part) || (chat && _filler.hasMatch(part))) continue;
      // Keep the graph and output bounded even for unbroken, long messages.
      if (part.length > 110) {
        yield '${String.fromCharCodes(part.runes.take(100))}…';
      } else {
        yield part;
      }
    }
  }
}

// Korean syllable bigrams let 산책을 and 산책하자 share a feature without
// requiring a morphological analyzer.
final _words = RegExp(r'[가-힣]{2,}|[a-z0-9]{2,}');

Set<String> _features(String text) {
  final features = <String>{};
  for (final match in _words.allMatches(text.toLowerCase())) {
    final word = match[0]!;
    if (word == '오늘' || word == '진짜' || word == '그냥') continue;
    if (word.codeUnitAt(0) < 0xac00) {
      features.add(word);
    } else {
      for (var i = 0; i < word.length - 1; i++) {
        features.add(word.substring(i, i + 2));
      }
    }
  }
  return features;
}

/// Weighted TextRank over a bounded, evenly spaced sample of distinct
/// sentences. Pick up to two salient excerpts in the order they were written.
List<String> _representative(Iterable<String> input) {
  final unique = input.toSet().toList();
  if (unique.length <= 1) return unique;
  final count = min(80, unique.length);
  final lines = List.generate(
    count,
    (i) => unique[(i * (unique.length - 1) / (count - 1)).round()],
  );
  final terms = lines.map(_features).toList();
  final weights = List.generate(count, (_) => List<double>.filled(count, 0));
  final totals = List<double>.filled(count, 0);
  for (var i = 0; i < count; i++) {
    for (var j = 0; j < i; j++) {
      final shared = terms[i].intersection(terms[j]).length;
      if (shared == 0) continue;
      final weight = shared / sqrt(terms[i].length * terms[j].length);
      weights[i][j] = weights[j][i] = weight;
      totals[i] += weight;
      totals[j] += weight;
    }
  }
  var scores = List<double>.filled(count, 1);
  for (var round = 0; round < 12; round++) {
    final next = List<double>.filled(count, 0.15);
    for (var i = 0; i < count; i++) {
      if (totals[i] == 0) continue;
      final share = 0.85 * scores[i] / totals[i];
      for (var j = 0; j < count; j++) {
        next[j] += share * weights[i][j];
      }
    }
    scores = next;
  }

  final order = List.generate(count, (i) => i)
    ..sort((a, b) {
      final byScore = scores[b].compareTo(scores[a]);
      if (byScore != 0) return byScore;
      final byTerms = terms[b].length.compareTo(terms[a].length);
      return byTerms != 0 ? byTerms : a.compareTo(b);
    });
  final first = order.first;
  for (final second in order.skip(1)) {
    if (weights[first][second] >= 0.8) continue;
    return [lines[min(first, second)], lines[max(first, second)]];
  }
  return [lines[first]];
}
