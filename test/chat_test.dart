import 'dart:convert';
import 'dart:typed_data';

import 'package:diairy/chat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2025, 7, 6, 14, 30);

  group('카카오톡 일기 날짜 제안', () {
    test('초안용 텍스트에서는 구분선과 타임스탬프만 걷어낸다', () {
      expect(stripChatTimestamp('--- 2025년 7월 6일 일요일 ---'), isEmpty);
      expect(stripChatTimestamp('2025. 7. 6. 오후 12:00, 한결 : 좋아'), ', 한결 : 좋아');
      const message = '다음 약속은 2025. 7. 6. 오후 12:00';
      expect(stripChatTimestamp(message), message);
    });

    test('PC 대화의 구분선에서 가장 최근 날짜를 고르고 원문을 보존한다', () {
      const text =
          '나와의 카카오톡 대화\n'
          '저장한 날짜 : 2025년 7월 6일 오후 11:11\n'
          '--------------- 2025년 7월 5일 토요일 ---------------\n'
          '[수연] [오후 3:00] 2025년 7월 7일 오전 10:00에 보자\n'
          '─── 2025년 7월 4일 ───\n'
          '[나] [오후 3:02] 그래 😊';
      final result = parseChat(text, now: now);
      expect(result.suggestedDate, DateTime(2025, 7, 5));
      expect(result.text, text);
    });

    test('모바일 메시지와 다양한 날짜 표기를 인식한다', () {
      for (final line in [
        '2025년 7월 6일 오전 9:07, 나 : 아침 먹자',
        '2025. 7. 6. 오후 12:00, 한결 : 좋아',
        '2025/7/6 23:59:00 | 한결 : 잘 자',
        '2025-07-06T10:07:31.500+09:00│나 : 안녕',
        '2025-7-6 1:00',
      ]) {
        expect(
          parseChat(line, now: now).suggestedDate,
          DateTime(2025, 7, 6),
          reason: line,
        );
      }
    });

    test('유효하지 않은 날짜와 시간, 내일 이후 날짜는 무시한다', () {
      const text =
          '---- 2009년 12월 31일 ----\n'
          '---- 2025년 2월 29일 ----\n'
          '---- 2025-04-31 ----\n'
          '2025. 7. 5. 오후 13:00, 이름 : 뭐해\n'
          '2025-07-04 24:00\n'
          '2025-07-08 10:00\n'
          '2025-07-05 23:59분\n'
          '2025-07-05\n'
          '아무 날짜도 없는 메시지';
      expect(parseChat(text, now: now).suggestedDate, isNull);
      expect(
        parseChat('--- 2024년 2월 29일 ---', now: now).suggestedDate,
        DateTime(2024, 2, 29),
      );
      expect(
        parseChat('2025-07-07 11:11', now: now).suggestedDate,
        DateTime(2025, 7, 7),
      );
    });
  });

  group('대화 파일 검증', () {
    test('UTF-8과 BOM이 있는 양쪽 바이트 순서의 UTF-16을 읽는다', () {
      const text = '안녕 😊\r\n  잘 잤어?\r응\t그래';
      final utf8Bytes = utf8.encode(text);
      final files = <List<int>>[
        utf8Bytes,
        [0xef, 0xbb, 0xbf, ...utf8Bytes],
        [
          0xff,
          0xfe,
          for (final unit in text.codeUnits) ...[unit & 0xff, unit >> 8],
        ],
        [
          0xfe,
          0xff,
          for (final unit in text.codeUnits) ...[unit >> 8, unit & 0xff],
        ],
      ];
      for (final bytes in files) {
        expect(decodeChat(bytes).text, '안녕 😊\n  잘 잤어?\n응\t그래');
      }
    });

    test('손상된 인코딩과 바이너리, 빈 텍스트는 거부한다', () {
      for (final bytes in <List<int>>[
        [0xc3],
        [0xff, 0xfe, 0x41],
        [0xfe, 0xff, 0xd8, 0x00],
        [0xff, 0xfe, 0x00, 0xdc],
        utf8.encode('%PDF-1.4'),
        utf8.encode('안녕\u0000'),
        utf8.encode('\uFEFF \t\r\n'),
      ]) {
        expect(() => decodeChat(bytes), throwsFormatException);
      }
    });

    test('파일 크기는 바이트, 텍스트 길이는 정규화한 UTF-16 단위로 제한한다', () {
      expect(
        () => decodeChat(Uint8List(maxFileBytes + 1)),
        throwsFormatException,
      );
      final text = '가\r\n' * 100000;
      expect(parseChat('\uFEFF$text').text.length, 200000);
      expect(() => parseChat('가$text'), throwsFormatException);
      expect(() => parseChat('😊' * 100001), throwsFormatException);
    });
  });
}
