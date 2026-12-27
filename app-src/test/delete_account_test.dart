import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:unison_voice/controller/consent_controller.dart';
import 'package:unison_voice/controller/locale_controller.dart';
import 'package:unison_voice/l10n/app_localizations.dart';
import 'package:unison_voice/services/auth_service.dart';
import 'package:unison_voice/services/device_identity.dart';
import 'package:unison_voice/services/local_store.dart';
import 'package:unison_voice/services/profile_store.dart';
import 'package:unison_voice/services/training_sample.dart';
import 'package:unison_voice/ui/settings_screen.dart';

/// Fix 3: account deletion is honest — the server decides; only on success
/// is anything deleted locally (ALL training samples + audio, not just the
/// current pseudonym's), and a failure keeps the user signed in with an error.
void main() {
  late InMemoryLocalStore store;
  late ConsentController consent;
  late LocaleController locale;
  late _FakeProfileStore profileStore;

  http.Client? handler;
  final tokenStore = _FakeKeyValueStore();

  AuthService authService() => AuthService(
        baseUrl: 'http://localhost:8000',
        storage: tokenStore,
        httpClient: handler,
      );

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [AppLocalizations.delegate],
      supportedLocales: const [Locale('en')],
      home: SettingsScreen(
        store: store,
        consent: consent,
        locale: locale,
        authService: authService(),
        profileStore: profileStore,
        pseudonym: 'currentpseudonym',
      ),
    ));
    await tester.pump();
    // initState fires /auth/me asynchronously; pump until _accountName lands.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  setUp(() async {
    store = InMemoryLocalStore();
    await store.open();
    consent = ConsentController(store);
    locale = LocaleController(store);
    await locale.setLanguage('en');
    await store.setSetting('output_mode', 'review'); // a marker to survive
    profileStore = _FakeProfileStore();
    // Sign-in state: the delete tile is only active when signed in.
    await tokenStore.write('account_session_token', 'test-token');
    handler = MockClient((request) async => http.Response('{"username": "tester"}', 200));
  });

  TrainingSample sample(String id) => TrainingSample(
        id: id,
        pseudonym: id, // different pseudonyms: deletion must not filter
        transcript: 'zwei brötchen bitte',
        correction: 'Zwei Brötchen, bitte.',
        consentVersion: 'v1',
        capturedAt: DateTime.utc(2026),
        audioRef: 'audio-$id.wav',
      );

  Future<void> runDeletion(WidgetTester tester) async {
    await pumpSettings(tester);
    // The delete tile sits below the fold in the settings list.
    await tester.scrollUntilVisible(find.text('Delete account'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Delete account'), warnIfMissed: true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget,
        reason: 'the confirmation dialog opened');
    await tester.enterText(find.byType(TextField), 'pw');
    await tester.tap(find.text('Yes, delete'));
    // Fixed pumps: a SnackBar keeps a dismiss timer alive, so settle would
    // never settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('server success deletes everything local and signs out',
      (tester) async {
    profileStore.stored.addAll([sample('a'), sample('b')]);
    handler = MockClient((request) async =>
        request.url.path.endsWith('/auth/me/delete')
            ? http.Response('{}', 200)
            : http.Response('{"username": "tester"}', 200));
    await runDeletion(tester);

    expect(await profileStore.samples(), isEmpty,
        reason: 'ALL training samples deleted, not only the current pseudonym');
    expect(profileStore.deletedAudioRefs, isNotEmpty,
        reason: 'audio files are deleted with the samples');
    expect((await store.setting('output_mode')), isNull,
        reason: 'the local store is wiped');
    expect(consent.cloudAllowed, isFalse);
    expect(consent.storeAllowed, isFalse);
  });

  testWidgets('server rejection deletes nothing and keeps the user signed in',
      (tester) async {
    profileStore.stored.addAll([sample('a')]);
    handler = MockClient((request) async =>
        request.url.path.endsWith('/auth/me/delete')
            ? http.Response('denied', 403)
            : http.Response('{"username": "tester"}', 200));
    await runDeletion(tester);

    expect((await profileStore.samples()).length, 1,
        reason: 'nothing is deleted when the server says no');
    expect((await store.setting('output_mode')), isNotNull,
        reason: 'the local store is untouched');
    expect(consent.cloudAllowed, isFalse); // undecided default
    expect(find.textContaining('Account deletion failed'), findsOneWidget,
        reason: 'the error is shown');
  });

  testWidgets('offline (request throws) deletes nothing', (tester) async {
    profileStore.stored.addAll([sample('a')]);
    handler = MockClient((request) async {
      // Signed in at startup, offline when the deletion is requested.
      if (request.url.path.endsWith('/auth/me/delete')) {
        throw Exception('offline');
      }
      return http.Response('{"username": "tester"}', 200);
    });
    await runDeletion(tester);

    expect((await profileStore.samples()).length, 1,
        reason: 'nothing is deleted when offline');
    expect(find.textContaining('Account deletion failed'), findsOneWidget);
  });
}

class _FakeProfileStore implements PersonalProfileStore {
  final stored = <TrainingSample>[];
  final deletedAudioRefs = <String>[];

  @override
  Future<void> open() async {}

  @override
  Future<void> addSample(TrainingSample sample) async => stored.add(sample);

  @override
  Future<List<TrainingSample>> samples() async => List.of(stored);

  @override
  Future<int> sampleCount() async => stored.length;

  @override
  Future<void> deleteSample(String id) async =>
      stored.removeWhere((s) => s.id == id);

  @override
  Future<void> deleteAllForUser(String pseudonym) async =>
      stored.removeWhere((s) => s.pseudonym == pseudonym);

  @override
  Future<Uint8List> exportAll(String pseudonym) => throw UnimplementedError();

  @override
  Future<void> deleteAudio(String audioRef) async =>
      deletedAudioRefs.add(audioRef);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fake KeyValueStore: tokens and settings live in memory.
class _FakeKeyValueStore implements KeyValueStore {
  final _values = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
