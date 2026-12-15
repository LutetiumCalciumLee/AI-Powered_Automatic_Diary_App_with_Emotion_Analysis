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
    final finder = find.text(text).first;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('좁은 화면에서 체험, 자동 초안, 저장, 수정, 삭제 및 체험 종료', (tester) async {
    final vault = await start(tester, const Size(360, 740));
    expect(find.text('비밀번호 설정'), findsOneWidget);
    await tap(tester, '예시 일기 둘러보기');
    expect(find.text('2025년 7월'), findsOneWidget);
    await tap(tester, '일기 쓰기');
    await tester.enterText(find.byType(TextField), '친구와 공원에 다녀왔다.');
    await tap(tester, '좋음');
    await tap(tester, '자동 초안 만들기');
    await tap(tester, '본문에 적용');
    expect(find.textContaining('기분이 좋았다'), findsOneWidget);
    await tap(tester, '일기 저장');
    expect(find.text('이달의 기록 1일'), findsOneWidget);
    await tap(tester, '일기 보기');
    await tester.enterText(find.byType(TextField), '공원');
    await tester.pumpAndSettle();
    expect(find.text('1편'), findsOneWidget);
    await tap(tester, '친구와 공원에 다녀왔다.\n\n오늘은 기분이 좋았다.');
    await tap(tester, '수정');
    await tap(tester, '일기 삭제');
    await tap(tester, '삭제');
    expect(find.text('이달의 기록 0일'), findsOneWidget);
    await tester.tap(find.byTooltip('체험 종료'));
    await tester.pumpAndSettle();
    expect(vault.hasPin, isFalse);
    expect(find.text('비밀번호 설정'), findsOneWidget);
  });

  testWidgets('큰 화면에서 예시 카드와 카톡 원문을 열고 돌아온다', (tester) async {
    await start(tester, const Size(1360, 900));
    await tap(tester, '예시 일기 둘러보기');
    await tap(tester, '일기 펼쳐보기');
    expect(find.text('분석 카드 예시'), findsOneWidget);
    await tap(tester, '카톡 원본');
    expect(find.textContaining('오늘도 같이 게임할래?'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('나의 일기'), findsOneWidget);
  });

  testWidgets('번호 확인이 다르면 저장하지 않고 다시 입력한다', (tester) async {
    final vault = await start(tester, const Size(320, 590));
    for (final digit in '01230124'.split('')) {
      await tap(tester, digit);
    }
    expect(find.textContaining('앞서 입력한 번호와 달라요'), findsOneWidget);
    expect(vault.hasPin, isFalse);
    await tap(tester, '처음부터');
    expect(find.text('비밀번호 설정'), findsOneWidget);
  });
}
