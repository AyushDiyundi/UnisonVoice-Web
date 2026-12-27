import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/app_router.dart';

/// The demo page's ?lang= sets only the STARTING language: a language later
/// chosen in the app's Settings always wins, and outside DEMO_MODE the query
/// parameter does nothing.
void main() {
  test('?lang=en starts the demo in English when no choice was made', () {
    expect(
      resolveStartLocale(
        demoMode: true, langParam: 'en', settingLanguage: 'system'),
      const Locale('en'),
    );
  });

  test('?lang=de starts the demo in German when no choice was made', () {
    expect(
      resolveStartLocale(
        demoMode: true, langParam: 'de', settingLanguage: 'system'),
      const Locale('de'),
    );
  });

  test('a later Settings choice wins over the starting language', () {
    expect(
      resolveStartLocale(
        demoMode: true, langParam: 'en', settingLanguage: 'de'),
      const Locale('de'),
      reason: 'the user picked German in Settings after starting in English');
    expect(
      resolveStartLocale(
        demoMode: true, langParam: 'de', settingLanguage: 'en'),
      const Locale('en'),
    );
  });

  test('outside DEMO_MODE the query parameter does nothing', () {
    expect(
      resolveStartLocale(
        demoMode: false, langParam: 'en', settingLanguage: 'system'),
      isNull,
      reason: 'the normal app follows its system/settings default');
  });

  test('an unknown lang parameter is ignored', () {
    expect(
      resolveStartLocale(
        demoMode: true, langParam: 'fr', settingLanguage: 'system'),
      isNull,
    );
  });
}
