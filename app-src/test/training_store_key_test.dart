import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/services/device_identity.dart';
import 'package:unison_voice/services/profile_store.dart';
import 'package:unison_voice/services/training_store.dart';
import 'package:unison_voice/services/training_sample.dart';

/// Fix 2: the training store must be opened with the SAME generated key the
/// profile store uses (never the hard-coded unison_dev_key fallback), and a
/// database created with a stale key must be deleted once and recreated.
void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('unison_training_key_test');
  });
  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('resolveKey generates and persists a 64-hex key', () async {
    final keyStore = _FakeKeyValueStore();
    final key = await ProfileStoreFactory.resolveKey(keyStore);
    expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(await keyStore.read('profile_db_key'), key,
        reason: 'the generated key is persisted for the next start');

    final again = await ProfileStoreFactory.resolveKey(keyStore);
    expect(again, key, reason: 'an existing valid key is reused, not rotated');
  });

  test('openResilient recreates a stale-key database once', () async {
    final sep = Platform.pathSeparator;
    final dbPath = '${tmp.path}${sep}training';
    // Seed the file as if written by a store with a DIFFERENT key.
    final stale = _FakeKeyedStore(dbPath, 'old');
    await stale.open();
    await File('${dbPath}_training.db').writeAsBytes([1]);

    final reopened = await SqlcipherTrainingStore.openResilient(
      dbPath: dbPath,
      key: 'new',
      storeFactory: (k) => _FakeKeyedStore(dbPath, k),
    );
    expect((await reopened.samples()), isEmpty,
        reason: 'the stale-key database was deleted once and recreated');
    final backups = tmp.listSync()
        .whereType<File>()
        .where((f) => f.path.contains('_training.db.bak'))
        .toList();
    expect(backups, hasLength(1), reason: 'the old file is kept as a backup');
    expect(await backups.single.readAsBytes(), [1],
        reason: 'the backup preserves the stale file byte for byte');
    expect(await File('${dbPath}_training.db').exists(), isTrue,
        reason: 'a fresh database exists at the original path');
  });

  test('openResilient leaves the file untouched on unrelated errors', () async {
    final sep = Platform.pathSeparator;
    final dbPath = '${tmp.path}${sep}io-error';
    // Seed the file, then make open() fail with an UNRELATED error.
    await File('${dbPath}_training.db').writeAsString('k|s1');

    await expectLater(
      SqlcipherTrainingStore.openResilient(
        dbPath: dbPath,
        key: 'k',
        storeFactory: (k) =>
            _FakeKeyedStore(dbPath, k, failureMessage: 'disk I/O error'),
      ),
      throwsException,
    );
    final file = File('${dbPath}_training.db');
    expect(await file.exists(), isTrue, reason: 'the file is untouched');
    expect(await file.readAsString(), 'k|s1');
    expect(
        tmp.listSync()
            .whereType<File>()
            .where((f) => f.path.contains('.bak')),
        isEmpty,
        reason: 'no backup is created for unrelated errors');
  });

  test('openResilient keeps a database that matches the key', () async {
    final sep = Platform.pathSeparator;
    final dbPath = '${tmp.path}${sep}keep';

    final first = _FakeKeyedStore(dbPath, 'k');
    await first.open();
    await first.addSample(TrainingSample(
      id: 's1',
      pseudonym: 'abc',
      transcript: 'zwei brötchen bitte',
      correction: 'Zwei Brötchen, bitte.',
      consentVersion: 'v1',
      capturedAt: DateTime.utc(2026),
    ));

    final reopened = await SqlcipherTrainingStore.openResilient(
      dbPath: dbPath,
      key: 'k',
      storeFactory: (k) => _FakeKeyedStore(dbPath, k),
    );
    expect((await reopened.samples()).length, 1,
        reason: 'a matching database must not be deleted');
  });

  test('unison_dev_key appears nowhere in lib/', () async {
    final libDir = Directory('lib');
    final offenders = <String>[];
    await for (final f in libDir.list(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (await f.readAsString().then((c) => c.contains('unison_dev_key'))) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}

/// Fake KeyValueStore for the profile factory.
class _FakeKeyValueStore implements KeyValueStore {
  final _values = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

/// Fake store standing in for SQLCipher: the "database" file carries the key
/// it was written with; open() throws when the key does not match (what
/// SQLCipher does with a wrong-key database file). [failureMessage] overrides
/// the error so other failure kinds (I/O, permissions) can be simulated.
class _FakeKeyedStore implements PersonalProfileStore {
  _FakeKeyedStore(this.dbPath, this.key, {this.failureMessage});
  final String? failureMessage;
  final String dbPath;
  final String key;

  File get _file => File('${dbPath}_training.db');

  @override
  Future<void> open() async {
    if (failureMessage != null) throw Exception(failureMessage!);
    if (await _file.exists()) {
      final content = await _file.readAsString();
      final parts = content.split('|');
      if (parts.first != key) {
        throw Exception(failureMessage ?? 'file is not a database');
      }
      // Load what the previous instance stored (a real database would
      // decrypt its rows here).
      _samples.addAll(parts.length > 1 && parts[1].isNotEmpty
          ? parts[1].split(',').map((id) => TrainingSample(
                id: id,
                pseudonym: 'abc',
                transcript: '',
                correction: '',
                consentVersion: 'v1',
                capturedAt: DateTime.utc(2026),
              ))
          : <TrainingSample>[]);
    } else {
      // A real database materialises its file on first open.
      await _file.writeAsString('$key|');
    }
  }

  Future<void> _write(List<TrainingSample> samples) async {
    await _file.writeAsString(
        '$key|${samples.map((s) => s.id).join(',')}');
  }

  @override
  Future<void> addSample(TrainingSample sample) async {
    _samples.add(sample);
    await _write(_samples);
  }

  final _samples = <TrainingSample>[];

  @override
  Future<List<TrainingSample>> samples() async => List.of(_samples);

  @override
  Future<void> deleteAllForUser(String pseudonym) async =>
      _samples.removeWhere((s) => s.pseudonym == pseudonym);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
