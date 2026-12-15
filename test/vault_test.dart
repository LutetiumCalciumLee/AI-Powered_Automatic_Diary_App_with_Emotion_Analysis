import 'package:diairy/vault.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  const initial = '{"body":"오늘은 한강 산책 🌱","chat":"내일 만나자"}';
  const updated = '{"body":"조금 더 걸었다."}';
  late Vault vault;
  late Database db;
  final record = stringMapStoreFactory.store('diary').record('vault');

  setUp(() async {
    db = await newDatabaseFactoryMemory().openDatabase('vault.db');
    vault = await Vault.inMemory(database: db);
  });

  tearDown(() => vault.close());

  test('설정 전에는 잘못된 비밀번호와 잠긴 상태의 쓰기를 거절한다', () async {
    expect(vault.hasPin, isFalse);
    expect(await vault.unlock('1234'), isNull);
    for (final pin in ['1', '12ab', '12345']) {
      await expectLater(vault.create(pin, initial), throwsFormatException);
    }
    await expectLater(vault.write(updated), throwsFormatException);
    expect(await record.get(db), isNull);
  });

  test('재실행 시 원문은 비밀번호로만 열리고 기존 일기는 덮어쓰지 않는다', () async {
    await vault.create('0123', initial);
    final saved = await record.get(db);
    expect(saved!.keys, unorderedEquals(['version', 'salt', 'box']));
    expect(saved.toString(), isNot(contains('한강')));
    vault.lock();
    vault = await Vault.inMemory(database: db);
    expect(vault.hasPin, isTrue);
    await expectLater(vault.create('1111', updated), throwsFormatException);
    await expectLater(vault.unlock('1234'), throwsFormatException);
    await expectLater(vault.write(updated), throwsFormatException);
    expect(await vault.unlock('0123'), initial);
    await vault.write(updated);
    vault.lock();
    await expectLater(vault.write(initial), throwsFormatException);
    expect(await vault.unlock('0123'), updated);
  });

  test('비밀번호를 변경해도 저장한 일기가 유지된다', () async {
    await vault.create('1234', initial);
    final before = await record.get(db);
    await expectLater(vault.changePin('4321', '9876'), throwsFormatException);
    await expectLater(vault.changePin('1234', '123'), throwsFormatException);
    expect(await record.get(db), before);
    await vault.changePin('1234', '9876');
    final after = await record.get(db);
    expect(after!['salt'], isNot(before!['salt']));
    expect(after['box'], isNot(before['box']));
    vault.lock();
    await expectLater(vault.unlock('1234'), throwsFormatException);
    expect(await vault.unlock('9876'), initial);
  });

  test('변조된 암호문을 열거나 새 일기로 교체하지 않는다', () async {
    await vault.create('1234', initial);
    final saved = (await record.get(db))!;
    final box = saved['box'] as String;
    final changed = (box.startsWith('A') ? 'B' : 'A') + box.substring(1);
    await record.put(db, {...saved, 'box': changed});
    vault.lock();
    vault = await Vault.inMemory(database: db);
    await expectLater(vault.unlock('1234'), throwsFormatException);
    await expectLater(vault.create('1234', updated), throwsFormatException);
    expect((await record.get(db))!['box'], changed);
  });

  test('오래된 세션으로 최근 변경 사항을 덮어쓰지 않는다', () async {
    await vault.create('1234', initial);
    final second = await Vault.inMemory(database: db);
    expect(await second.unlock('1234'), initial);
    await vault.write(updated);
    await expectLater(second.write(initial), throwsFormatException);
    second.lock();
    vault = await Vault.inMemory(database: db);
    expect(await vault.unlock('1234'), updated);
  });

  test('다른 세션에서 바꾼 비밀번호가 잠긴 세션에도 적용된다', () async {
    await vault.create('1234', initial);
    final second = await Vault.inMemory(database: db);
    await vault.changePin('1234', '9876');
    await expectLater(second.unlock('1234'), throwsFormatException);
    expect(await second.unlock('9876'), initial);
    second.lock();
  });

  test('잠금 해제 도중 다시 잠그면 쓰기 권한이 복구되지 않는다', () async {
    await vault.create('1234', initial);
    vault.lock();
    final pending = vault.unlock('1234');
    vault.lock();
    await expectLater(pending, throwsFormatException);
    await expectLater(vault.write(updated), throwsFormatException);
  });
}
