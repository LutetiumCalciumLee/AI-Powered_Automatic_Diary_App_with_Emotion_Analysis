import 'dart:convert';
import 'dart:typed_data';

const int maxFileBytes = 2 * 1024 * 1024;
const _maxTextLength = 200000;
const _tooLong = '대화가 너무 길어요. 20만 자 이하로 나누어 가져와 주세요.';
const _invalidText = 'UTF-8 또는 BOM이 있는 UTF-16 형식의 대화 파일(.txt)을 선택해 주세요.';

class ImportedChat {
  const ImportedChat(this.text, this.suggestedDate);

  final String text;
  final DateTime? suggestedDate;
}

ImportedChat decodeChat(List<int> bytes, {DateTime? now}) {
  if (bytes.length > maxFileBytes) {
    throw const FormatException('파일이 너무 커요. 2MB 이하의 대화 파일을 선택해 주세요.');
  }

  final littleEndian =
      bytes.length >= 2 && bytes[0] == 0xff && bytes[1] == 0xfe;
  final bigEndian = bytes.length >= 2 && bytes[0] == 0xfe && bytes[1] == 0xff;
  final String text;
  if (littleEndian || bigEndian) {
    if (bytes.length.isOdd) throw const FormatException(_invalidText);
    final units = Uint16List(bytes.length ~/ 2 - 1);
    for (var i = 2; i < bytes.length; i += 2) {
      units[i ~/ 2 - 1] = littleEndian
          ? bytes[i] | (bytes[i + 1] << 8)
          : (bytes[i] << 8) | bytes[i + 1];
    }
    text = String.fromCharCodes(units);
  } else {
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException(_invalidText);
    }
  }
  return parseChat(text, now: now);
}

ImportedChat parseChat(String text, {DateTime? now}) {
  // Allow a leading BOM and CRLF for every line before applying the text limit.
  if (text.length > _maxTextLength * 2 + 1) {
    throw const FormatException(_tooLong);
  }
  final normalized = (text.startsWith('\uFEFF') ? text.substring(1) : text)
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.length > _maxTextLength) {
    throw const FormatException(_tooLong);
  }
  if (normalized.startsWith('%PDF-') || normalized.runes.any(_isNonText)) {
    throw const FormatException(_invalidText);
  }
  if (normalized.trim().isEmpty) {
    throw const FormatException('가져올 대화 내용이 비어 있어요.');
  }
  return ImportedChat(
    normalized,
    _latestDate(normalized, now ?? DateTime.now()),
  );
}

bool _isNonText(int rune) {
  if (rune == 0x09 || rune == 0x0a) return false;
  return rune < 0x20 ||
      (rune >= 0x7f && rune <= 0x9f) ||
      (rune >= 0xd800 && rune <= 0xdfff) ||
      (rune >= 0xfdd0 && rune <= 0xfdef) ||
      (rune & 0xffff) >= 0xfffe;
}

const _dateFormats = [
  r'(\d{4})년[ \t]*(\d{1,2})월[ \t]*(\d{1,2})일',
  r'(\d{4})\.[ \t]*(\d{1,2})\.[ \t]*(\d{1,2})\.?',
  r'(\d{4})-(\d{1,2})-(\d{1,2})',
  r'(\d{4})/(\d{1,2})/(\d{1,2})',
];
const _time =
    r'(?:[ \t]*(?:오전|오후)[ \t]*(?:0?[1-9]|1[0-2])|(?:[ \t]+|T)(?:[01]?\d|2[0-3]))'
    r':[0-5]\d(?::[0-5]\d(?:\.\d{1,9})?)?(?:Z|[+-]\d{2}:?\d{2})?';

// Recognize PC date separators and mobile message timestamps only. An export
// timestamp or a date mentioned inside a message should not move the diary.
final _datePatterns = [
  for (final date in _dateFormats) ...[
    RegExp(
      '^[ \t]*[-─—]{3,}[ \t]*$date'
      r'(?:[ \t]*[월화수목금토일]요일)?[ \t]*[-─—]{3,}[ \t]*$',
    ),
    RegExp(
      '^[ \t]*$date$_time'
      r'(?=$|[ \t,│|])',
    ),
  ],
];

RegExpMatch? _timestamp(String line) {
  if (line.length < 13) return null;
  for (final pattern in _datePatterns) {
    final match = pattern.firstMatch(line);
    if (match != null) return match;
  }
  return null;
}

/// Removes a PC date separator or mobile timestamp for draft generation.
/// Keeps the sender, delimiter, and message body intact.
String stripChatTimestamp(String line) {
  final match = _timestamp(line);
  return match == null ? line : line.substring(match.end);
}

DateTime? _latestDate(String text, DateTime now) {
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  DateTime? latest;
  for (final line in LineSplitter.split(text)) {
    final match = _timestamp(line);
    if (match == null) continue;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime(year, month, day);
    // DateTime rolls invalid dates (e.g. April 31) into the following month.
    if (year >= 2010 &&
        date.year == year &&
        date.month == month &&
        date.day == day &&
        !date.isAfter(tomorrow) &&
        (latest == null || date.isAfter(latest))) {
      latest = date;
    }
  }
  return latest;
}
