import 'package:diairy/draft.dart';
import 'package:flutter_test/flutter_test.dart';

String draft({String chat = '', String notes = '', String mood = '평범함'}) =>
    offlineDraft(transcript: chat, notes: notes, moodLabel: mood);

void main() {
  test(
    'PC and mobile exports contribute quotes, never sender labels or dates',
    () {
      const text = '''
수연님과 카카오톡 대화
저장한 날짜 : 2025년 7월 7일 오전 10:21
--------------- 2025년 7월 6일 일요일 ---------------
[수연] [오후 1:20] 한강으로 산책 갈래?
[재혁] [오후 1:21] 응!
[수연] [오후 1:21] 사진 2장
2025. 7. 6. 오후 1:22, 재혁 : 노을도 보고 오자
''';
      final textDraft = draft(chat: text);
      expect(textDraft, contains('“한강으로 산책 갈래?”'));
      expect(textDraft, contains('“노을도 보고 오자”'));
      expect(textDraft, isNot(matches(RegExp('수연|재혁|2025|오후|사진|응!'))));
    },
  );

  test(
    'notes and selected mood stay separate from other people’s experiences',
    () {
      final text = draft(
        chat: '2025년 7월 6일 오후 4:00, 지현 : 나는 오늘 발표가 무서웠어.',
        notes: '정원에 나가 꽃에 물을 주었다.',
        mood: '좋음',
      );
      expect(text, startsWith('정원에 나가 꽃에 물을 주었다.'));
      expect(text, contains('“나는 오늘 발표가 무서웠어.”'));
      expect(text, endsWith('오늘은 기분이 좋았다.'));
    },
  );

  test('notes alone can be fragments or complete sentences', () {
    expect(draft(notes: '첫 출근', mood: '나쁨'), contains('‘첫 출근’'));
    expect(draft(notes: '첫 출근', mood: '나쁨'), endsWith('오늘은 기분이 좋지 않았다.'));
    expect(draft(notes: '버스를 탔다. 비가 왔다.'), startsWith('버스를 탔다. 비가 왔다.'));
  });

  test('recurring topics outrank an unrelated message, in source order', () {
    const text = '''
공휴일 고속도로 통행료 면제 안내 공지가 올라왔어
한강에서 산책할까?
한강에서 산책할까?
산책하고 나서 저녁 먹자
''';
    final result = draft(chat: text);
    expect(result, isNot(contains('고속도로')));
    expect('산책할까'.allMatches(result), hasLength(1));
    expect(result.indexOf('산책할까'), lessThan(result.indexOf('저녁')));
    expect(result, draft(chat: text));
  });

  test('empty chats and non-message lines cannot create a mood-only entry', () {
    for (final chat in [
      '  ',
      '이모티콘\n[이름] [오전 9:01] ㅋㅋㅋㅋ 😄\n삭제된 메시지입니다.',
      '저장한 날짜 : 2025. 7. 6.\n2025. 7. 6. 일요일\n사진\n파일: 이름.pdf',
      'https://example.org\n응\n네!',
    ]) {
      expect(() => draft(chat: chat), throwsFormatException);
    }
  });

  test('caps excerpts at a Unicode boundary and rejects oversized input', () {
    final text = draft(chat: '한${'🙂' * 99999}');
    expect(text.length, lessThan(300));
    expect(text, contains('🙂…'));
    expect(() => draft(chat: '한' * 200001), throwsFormatException);
    expect(() => draft(notes: '한' * 200001), throwsFormatException);
  });
}
