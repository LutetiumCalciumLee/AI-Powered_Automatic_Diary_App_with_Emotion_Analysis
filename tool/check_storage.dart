// Standalone release-mode check with an isolated, disposable IndexedDB database.
import 'package:diairy/diary.dart';
import 'package:diairy/vault.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast_web/sembast_web.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String status;
  try {
    await checkStorage();
    status = 'PASS · IndexedDB / PIN / Korean text / chat / cards';
  } catch (e) {
    status = 'FAIL · $e';
  }
  runApp(
    MaterialApp(
      home: Scaffold(body: Center(child: Text(status))),
    ),
  );
}

Future<void> checkStorage() async {
  final name = 'diairy-test-${DateTime.now().microsecondsSinceEpoch}';
  final db = await databaseFactoryWeb.openDatabase(name);
  final initial = await Vault.open(database: db);
  const pin = '0559';
  final date = DateTime(2025, 7, 6);
  final item = demoDiary()[date]!;
  await initial.create(pin, '[]');
  await Diary([], initial.write).save(item);
  await initial.close();

  final reopened = await Vault.open(
    database: await databaseFactoryWeb.openDatabase(name),
  );
  try {
    try {
      await reopened.unlock('1111');
      throw StateError('Wrong PIN accepted');
    } on FormatException {
      // Expected.
    }
    final data = await reopened.unlock(pin);
    final restored = Diary.decode(data!, reopened.write);
    final actual = restored[date]!;
    if (actual.body != item.body ||
        actual.transcript != item.transcript ||
        !mapEquals(actual.cards, item.cards)) {
      throw StateError('Diary contents changed after closing the database.');
    }
  } finally {
    await reopened.close();
    await databaseFactoryWeb.deleteDatabase(name);
  }
}
