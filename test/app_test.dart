import 'package:diairy/main.dart';
import 'package:diairy/vault.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<Vault> start(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final vault = (await tester.runAsync(() => Vault.inMemory()))!;
    addTearDown(vault.close);
    await tester.pumpWidget(DiaryApp(vault: vault));
    await tester.pumpAndSettle();
    return vault;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tool(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  testWidgets('홈의 날짜를 눌러 열고, 작성 중 탭을 전환해도 초안을 유지한다', (tester) async {
    await start(tester, const Size(393, 800));
    expect(find.text('당신이 맞나요?'), findsOneWidget);
    await tap(tester, '예시 일기 둘러보기');
    expect(find.text('2025년 7월'), findsOneWidget);
    expect(find.text('일주일간 기분 변화'), findsOneWidget);
    expect(tester.getCenter(find.text('일기보기')).dx, closeTo(196.5, 1));
    await tool(tester, '다음 달');
    expect(find.text('2025년 8월'), findsOneWidget);
    await tool(tester, '이전 달');
    await tap(tester, '7');
    expect(find.text('2025년 7월 7일'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '작성 중인 내용');
    await tap(tester, '홈');
    await tap(tester, '8');
    expect(find.text('다른 일기를 열까요?'), findsOneWidget);
    await tap(tester, '취소');
    await tap(tester, '일기쓰기');
    expect(find.text('작성 중인 내용'), findsOneWidget);
    expect(find.text('2025년 7월 7일'), findsOneWidget);
    await tap(tester, '홈');
    await tap(tester, '8');
    await tap(tester, '열기');
    expect(find.text('작성 중인 내용'), findsNothing);
    expect(find.text('2025년 7월 8일'), findsOneWidget);
  });

  testWidgets('좁은 화면에서 체험, 자동 초안, 저장, 검색, 수정, 삭제 및 체험 종료', (tester) async {
    final vault = await start(tester, const Size(360, 740));
    expect(find.text('비밀번호 설정'), findsOneWidget);
    await tap(tester, '예시 일기 둘러보기');
    await tap(tester, '일기쓰기');
    expect(find.text('오늘의 기분'), findsOneWidget);
    expect(find.text('AI로 쓰기'), findsNothing);
    await tester.enterText(find.byType(TextField), '친구와 공원에 다녀왔다.');
    await tap(tester, '좋음');
    await tap(tester, '자동 초안 만들기');
    await tap(tester, '본문에 적용');
    expect(find.textContaining('기분이 좋았다'), findsOneWidget);
    await tap(tester, '저장');
    expect(find.text('일기 내용'), findsOneWidget);
    await tap(tester, '뒤로');
    await tap(tester, '일기보기');
    await tool(tester, '일기 검색');
    await tester.enterText(find.byType(TextField), '공원');
    await tester.pumpAndSettle();
    await tap(tester, '친구와 공원에 다녀왔다.\n\n오늘은 기분이 좋았다.');
    await tap(tester, '수정');
    expect(find.text('일기 수정'), findsOneWidget);
    await tap(tester, '삭제');
    await tap(tester, '삭제');
    expect(find.text('검색 결과가 없어요.'), findsOneWidget);
    await tap(tester, '홈');
    await tool(tester, '설정');
    await tap(tester, '체험 종료');
    expect(vault.hasPin, isFalse);
    expect(find.text('비밀번호 설정'), findsOneWidget);
  });

  testWidgets('큰 화면에서 분석 카드와 원문을 한 화면에서 읽고 달력으로 돌아온다', (tester) async {
    await start(tester, const Size(1360, 900));
    await tap(tester, '예시 일기 둘러보기');
    await tap(tester, '6');
    expect(find.text('2025년 7월 6일의 일기'), findsOneWidget);
    for (final title in [
      '요약',
      '상황 설명',
      '감정 표현',
      '공감과 인정',
      '따뜻한 위로',
      '실용적 제안',
      '카톡 원본',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.textContaining('오늘 롤'), findsOneWidget);
    await tap(tester, '뒤로');
    expect(find.text('2025년 7월'), findsOneWidget);
  });

  testWidgets('번호 확인이 다르면 저장하지 않고 다시 입력한다', (tester) async {
    final vault = await start(tester, const Size(320, 590));
    await tester.enterText(find.byType(TextField), '0123');
    await tap(tester, '비밀번호 설정');
    await tester.enterText(find.byType(TextField), '0124');
    await tap(tester, '확인');
    expect(find.textContaining('앞서 입력한 번호와 달라요'), findsOneWidget);
    expect(vault.hasPin, isFalse);
    await tap(tester, '처음부터');
    expect(find.text('비밀번호 설정'), findsOneWidget);
  });
}
