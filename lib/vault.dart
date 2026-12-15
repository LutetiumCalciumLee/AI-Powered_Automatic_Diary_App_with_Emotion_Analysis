import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:sembast/sembast_memory.dart';

import 'vault_io.dart' if (dart.library.js_interop) 'vault_web.dart';

// Only send serializable values to the worker isolate. The web implementation
// of compute runs on the main isolate and can use the browser's Web Crypto API.
Future<List<int>> _derive(
  ({String pin, List<int> salt, int rounds}) input,
) async {
  final kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: input.rounds,
    bits: 256,
  );
  final key = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(input.pin)),
    nonce: input.salt,
  );
  return (await key.extractBytes()).toList(growable: false);
}

/// Stores one authenticated, encrypted snapshot. A PIN change replaces both
/// the salt and the ciphertext in a single transaction.
class Vault {
  Vault._(this._database, this._snapshot, this._rounds);

  static final _record = stringMapStoreFactory.store('diary').record('vault');
  static final _cipher = AesGcm.with256bits();
  static const _invalidData = FormatException('저장된 일기를 읽을 수 없어요.');

  final Database _database;
  final int _rounds;
  Map<String, Object?>? _snapshot;
  SecretKey? _key;
  int _generation = 0;

  bool get hasPin => _snapshot != null;

  static Future<Vault> open({Database? database}) async {
    final db = database ?? await openVaultDatabase();
    // Version 1 uses PBKDF2-HMAC-SHA256 with 120,000 iterations.
    return Vault._(db, await _record.get(db), 120000);
  }

  @visibleForTesting
  static Future<Vault> inMemory({Database? database}) async {
    final db =
        database ?? await newDatabaseFactoryMemory().openDatabase('test.db');
    return Vault._(db, await _record.get(db), 2);
  }

  static void _checkPin(String pin) {
    if (!RegExp(r'^[0-9]{4}$').hasMatch(pin)) {
      throw const FormatException('숫자 4자리를 입력해 주세요.');
    }
  }

  void _checkGeneration(int generation) {
    if (generation != _generation) {
      throw const FormatException('일기 상태가 바뀌었어요. 다시 시도해 주세요.');
    }
  }

  Future<SecretKey> _deriveKey(String pin, List<int> salt) async {
    final bytes = await compute(_derive, (
      pin: pin,
      salt: salt,
      rounds: _rounds,
    ));
    return SecretKeyData(bytes, overwriteWhenDestroyed: true);
  }

  Future<({SecretKey key, String data})> _decrypt(String pin) async {
    final snapshot = _snapshot!;
    if (snapshot['version'] != 1 ||
        snapshot['salt'] is! String ||
        snapshot['box'] is! String) {
      throw _invalidData;
    }
    final List<int> salt;
    final List<int> bytes;
    try {
      salt = base64Decode(snapshot['salt'] as String);
      bytes = base64Decode(snapshot['box'] as String);
    } on FormatException {
      throw _invalidData;
    }
    final nonceLength = _cipher.nonceLength;
    final macLength = _cipher.macAlgorithm.macLength;
    if (salt.length != 16 || bytes.length < nonceLength + macLength) {
      throw _invalidData;
    }
    final box = SecretBox.fromConcatenation(
      bytes,
      nonceLength: nonceLength,
      macLength: macLength,
      copy: false,
    );
    final key = await _deriveKey(pin, salt);
    try {
      final plaintext = await _cipher.decrypt(box, secretKey: key);
      return (key: key, data: utf8.decode(plaintext));
    } on SecretBoxAuthenticationError {
      key.destroy();
      throw const FormatException('비밀번호가 다르거나 일기 데이터가 손상됐어요.');
    }
  }

  Future<String?> unlock(String pin) async {
    _checkPin(pin);
    if (!hasPin) return null;
    lock();
    final generation = _generation;
    // A different browser tab may have changed the PIN while we were locked.
    final latest = await _record.get(_database);
    _checkGeneration(generation);
    if (latest == null) throw _invalidData;
    _snapshot = latest;
    final unlocked = await _decrypt(pin);
    _checkGeneration(generation);
    _key = unlocked.key;
    return unlocked.data;
  }

  Future<void> create(String pin, String data) async {
    if (hasPin) throw const FormatException('이미 비밀번호가 설정되어 있어요.');
    await _setPin(pin, data, _generation);
  }

  Future<void> changePin(String current, String next) async {
    if (_key == null) throw const FormatException('먼저 잠금을 해제해 주세요.');
    _checkPin(current);
    _checkPin(next);
    final generation = _generation;
    final unlocked = await _decrypt(current);
    unlocked.key.destroy();
    await _setPin(next, unlocked.data, generation);
  }

  Future<void> _setPin(String pin, String data, int generation) async {
    _checkPin(pin);
    final random = Random.secure();
    final salt = List.generate(16, (_) => random.nextInt(256));
    final key = await _deriveKey(pin, salt);
    await _commit(data, key, base64Encode(salt), generation);
  }

  Future<void> write(String data) async {
    final key = _key;
    if (key == null) throw const FormatException('먼저 잠금을 해제해 주세요.');
    await _commit(data, key, _snapshot!['salt'] as String, _generation);
  }

  Future<void> _commit(
    String data,
    SecretKey key,
    String salt,
    int generation,
  ) async {
    final box = await _cipher.encrypt(utf8.encode(data), secretKey: key);
    final snapshot = <String, Object?>{
      'version': 1,
      'salt': salt,
      'box': base64Encode(box.concatenation()),
    };
    await _database.transaction((txn) async {
      final persisted = await _record.get(txn);
      _checkGeneration(generation);
      // Another session may have written since this vault was opened.
      if (!mapEquals(persisted, _snapshot)) {
        throw const FormatException('다른 곳에서 일기가 변경됐어요. 앱을 다시 열어 주세요.');
      }
      await _record.put(txn, snapshot);
    });
    _snapshot = snapshot;
    // A lock during the transaction must never leave the app unlocked.
    if (_generation == generation) {
      if (!identical(key, _key)) _key?.destroy();
      _key = key;
      _generation++;
    }
  }

  void lock() {
    _generation++;
    _key?.destroy();
    _key = null;
  }

  Future<void> close() {
    lock();
    return _database.close();
  }
}
