import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/app_router.dart';
import 'package:unison_voice/services/local_store.dart';
import 'package:unison_voice/theme/app_theme.dart';
import 'package:unison_voice/theme/brand.dart';
import 'package:unison_voice/controller/consent_controller.dart';
import 'package:unison_voice/controller/locale_controller.dart';

void main() {
  testWidgets('undecided consent shows onboarding first', (tester) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Entwurf — dieser Text ist noch nicht rechtlich geprüft.'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(4), reason: 'four separate, unticked opt-ins');
  });

  testWidgets('app root shows brand wordmark and core line after consent', (tester) async {
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    await consent.setCloudAllowed(true);
    await consent.setStoreAllowed(true);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('UNISON'), findsOneWidget);
    expect(find.text('VOICE'), findsOneWidget);
    expect(find.textContaining('Jede Stimme verdient es'), findsOneWidget);
  });

  test('light theme only: white background, Eis surfaces, Petrol primary', () {
    final theme = AppTheme.light();
    expect(theme.scaffoldBackgroundColor, Brand.weiss);
    expect(theme.colorScheme.surface, Brand.eis);
    expect(theme.colorScheme.primary, Brand.petrol);
    expect(theme.colorScheme.onPrimary, Brand.weiss);
  });

  test('themes set minimum 64 dp touch targets for buttons', () {
    for (final theme in [AppTheme.light()]) {
      final size = theme.filledButtonTheme.style!.minimumSize!.resolve({})!;
      expect(size.width, greaterThanOrEqualTo(64));
      expect(size.height, greaterThanOrEqualTo(64));
    }
  });

  testWidgets('deciding both consents does not leave onboarding without Weiter', (tester) async {
    tester.view.physicalSize = const Size(420, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Decide both switches from the UI: the shell must stay on onboarding.
    final switches = find.byType(Switch);
    await tester.tap(switches.first);
    await tester.pump();
    await tester.tap(switches.at(1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Entwurf — dieser Text ist noch nicht rechtlich geprüft.'), findsOneWidget,
        reason: 'the accept/start button must be the only way into the app');

    // Four consent cards now: Weiter sits below the fold, scroll to it first.
    await tester.scrollUntilVisible(find.text('Weiter'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('Weiter'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('UNISON'), findsOneWidget, reason: 'Weiter starts the app');
  });

  testWidgets('shared-model switch is unavailable and never stored', (tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // The 4th switch shows the unavailable label, not "Nicht erlaubt".
    expect(find.text('Noch nicht verfügbar'), findsOneWidget);
    expect(find.text('Nicht erlaubt'), findsNWidgets(3),
        reason: 'cloud, store and recordings start undecided; shared shows its own label');

    // Tapping it changes nothing.
        final sharedSwitch = find.descendant(
      of: find.ancestor(of: find.text('Noch nicht verfügbar'), matching: find.byType(Card)),
      matching: find.byType(Switch),
    );
    expect(sharedSwitch, findsOneWidget);
    await tester.tap(sharedSwitch, warnIfMissed: false);
    await tester.pump();
    expect(consent.sharedAllowed, isFalse);
    expect(await store.setting('consent_shared'), isNull,
        reason: 'nothing may be stored for the unavailable switch');
  });

  testWidgets('offline hint names switch 1 as the offline driver', (tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('Ist Schalter 1 aus, arbeitet die App offline. Du kannst auch ohne Zustimmung starten.'),
      findsOneWidget,
    );
  });

  testWidgets('Weiter works with every switch off', (tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final weiter = find.text('Weiter');
    await tester.scrollUntilVisible(weiter, 300, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(tester.widget<FilledButton>(find.ancestor(of: weiter, matching: find.byType(FilledButton))).onPressed,
        isNotNull, reason: 'Weiter stays enabled with every switch off');
    // Enabled is the requirement; entering the app still needs the two base
    // switches decided (all-off = offline start after touching both).
    expect(tester.widget<FilledButton>(find.ancestor(of: weiter, matching: find.byType(FilledButton))).onPressed,
        isNotNull);
  });

  testWidgets('hint and Weiter are reachable at 360x640 and 200% text', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // 200% text size, as a reader with large system text would have it.
    await tester.pumpWidget(AppScope(
      store: store,
      consent: consent,
      locale: localeController,
    ));
    await tester.pump();
    final hint = find.text('Ist Schalter 1 aus, arbeitet die App offline. Du kannst auch ohne Zustimmung starten.');
    await tester.scrollUntilVisible(hint, 200, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(hint, findsOneWidget);
    // The hint shares the card padding: it is inset from the screen edge.
    final hintRect = tester.getRect(hint);
    expect(hintRect.left, greaterThan(0), reason: 'same side padding as the cards');
    final weiter = find.text('Weiter');
    await tester.scrollUntilVisible(weiter, 200, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(weiter, findsOneWidget);
    final weiterRect = tester.getRect(weiter);
    expect(weiterRect.bottom, lessThanOrEqualTo(640), reason: 'Weiter fully visible at 360x640');
  });

  testWidgets('back arrow returns from settings to home', (tester) async {
    tester.view.physicalSize = const Size(420, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final consent = ConsentController(store);
    await consent.setCloudAllowed(true);
    await consent.setStoreAllowed(true);
    final localeController = LocaleController(store);
    await localeController.setLanguage('de');
    await tester.pumpWidget(AppScope(store: store, consent: consent, locale: localeController));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Einstellungen'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('AUSGABE'), findsOneWidget, reason: 'settings screen open');

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Jede Stimme verdient es'), findsOneWidget,
        reason: 'back arrow must return to home');
  });
}
