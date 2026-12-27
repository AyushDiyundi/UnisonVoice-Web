import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/controller/locale_controller.dart';
import 'package:unison_voice/services/local_store.dart';

/// The demo pages' ?lang= starting default is ADOPTED into the controller
/// without being stored, so the Settings control shows the effective
/// language and an explicit choice still wins and persists.
void main() {
  late InMemoryLocalStore store;
  late LocaleController controller;

  setUp(() async {
    store = InMemoryLocalStore();
    await store.open();
    controller = LocaleController(store);
    await controller.load();
  });

  test('default is German with nothing stored', () {
    expect(controller.language, 'de');
    expect(controller.hasStoredLanguage, isFalse);
  });

  test('adoptLanguage changes the language without storing it', () async {
    controller.adoptLanguage('en');
    expect(controller.language, 'en');
    expect(controller.hasStoredLanguage, isFalse,
        reason: 'the starting default must not become a stored choice');
    expect(await store.setting('ui_language'), isNull);
  });

  test('setLanguage stores the choice and marks it stored', () async {
    controller.adoptLanguage('en'); // started English via the demo page
    await controller.setLanguage('de'); // the user picks German in Settings
    expect(controller.language, 'de');
    expect(controller.hasStoredLanguage, isTrue);
    expect(await store.setting('ui_language'), 'de',
        reason: 'the explicit choice persists across restarts');
  });

  test('a stored choice survives load()', () async {
    await controller.setLanguage('en');
    final fresh = LocaleController(store);
    await fresh.load();
    expect(fresh.language, 'en');
    expect(fresh.hasStoredLanguage, isTrue);
  });
}
