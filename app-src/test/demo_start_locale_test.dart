import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/app_router.dart';

/// The demo page's ?lang= sets only the STARTING language: a language later
/// chosen in the app's Settings always wins, and outside DEMO_MODE the query
/// parameter does nothing. The app's own default stays German.
void main() {
  test('?lang=en starts the demo in English when nothing was stored', () {
    expect(
      resolveStartLocale(
        demoMode: true,
        langParam: 'en',
        settingLanguage: 'de',
        hasStoredLanguage: false),
      const Locale('en'),
    );
  });

  test('?lang=de starts the demo in German', () {
    expect(
      resolveStartLocale(
        demoMode: true,
        langParam: 'de',
        settingLanguage: 'de',
        hasStoredLanguage: false),
      const Locale('de'),
    );
  });

  test('a stored Settings choice always wins', () {
    expect(
      resolveStartLocale(
        demoMode: true,
        langParam: 'en',
        settingLanguage: 'de',
        hasStoredLanguage: true),
      const Locale('de'),
      reason: 'the user picked German in Settings after starting in English');
    expect(
      resolveStartLocale(
        demoMode: true,
        langParam: 'de',
        settingLanguage: 'en',
        hasStoredLanguage: true),
      const Locale('en'),
    );
  });

  test('outside DEMO_MODE the query parameter does nothing', () {
    expect(
      resolveStartLocale(
        demoMode: false,
        langParam: 'en',
        settingLanguage: 'de',
        hasStoredLanguage: false),
      const Locale('de'),
      reason: 'the normal app keeps its German default');
  });

  test('an unknown lang parameter falls back to the German default', () {
    expect(
      resolveStartLocale(
        demoMode: true,
        langParam: 'fr',
        settingLanguage: 'de',
        hasStoredLanguage: false),
      const Locale('de'),
    );
  });
}
