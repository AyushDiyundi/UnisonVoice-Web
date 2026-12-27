import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'device_identity.dart';
import 'ffi_store.dart';
import 'local_store.dart';
import 'sqlcipher_store.dart';

/// Opens the profile store for the platform:
/// - iOS/Android: SQLCipher, key in the secure storage (Keychain/Keystore),
///   created on first use; user data excluded from cloud backups via the
///   platform backup rules in the runner projects.
/// - Web: in-memory store (documented gap: no SQLCipher in the browser).
class ProfileStoreFactory {
  ProfileStoreFactory({KeyValueStore? storage}) : _storage = storage;

  final KeyValueStore? _storage;

  /// The key used for the profile database of the last [open] call — the
  /// training store must be opened with the same key.
  String? lastKey;

  static const _dbKeyStorageKey = 'profile_db_key';
  static final Random _random = Random.secure();

  Future<LocalStore> open() async {
    if (kIsWeb) {
      final store = InMemoryLocalStore();
      await store.open();
      return store;
    }
    final key = await resolveKey(_storage ?? SecureKeyValueStore());
    final store = SqlcipherLocalStore(dbPath: 'unison_profile', key: key);
    await store.open();
    lastKey = key;
    return store;
  }

  /// Reads the database key from storage or generates and persists a fresh
  /// 64-hex one. Static so the key contract is testable without SQLCipher.
  static Future<String> resolveKey(KeyValueStore keyStore) async {
    var key = await keyStore.read(_dbKeyStorageKey);
    if (key == null || !RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) {
      key = List.generate(32, (_) => _random.nextInt(256))
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      await keyStore.write(_dbKeyStorageKey, key);
    }
    return key;
  }
}
