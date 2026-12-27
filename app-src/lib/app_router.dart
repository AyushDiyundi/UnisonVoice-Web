import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'l10n/app_localizations.dart';
import 'theme/app_theme.dart';

import 'controller/consent_controller.dart';
import 'controller/talk_controller.dart';
import 'controller/locale_controller.dart';
import 'services/demo_mode.dart';
import 'services/local_store.dart';
import 'services/profile_store.dart';
import 'services/training_store.dart';
import 'services/training_sample.dart';
import 'services/auth_service.dart';
import 'services/server_endpoint.dart';
import 'services/session.dart';
import 'ui/glossary_screen.dart';
import 'ui/intro_splash.dart';
import 'ui/home_shell.dart';
import 'ui/result_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/talk_screen.dart';

/// App navigation. Real URL routes so the browser Back button pops within
/// Flutter (no reload, no state loss) and every non-Talk screen has a
/// visible back button.
/// The locale the app starts in: an explicit Settings choice always wins;
/// the demo pages' ?lang= parameter applies only as the starting default in
/// DEMO_MODE builds (the app's own default stays German).
Locale? resolveStartLocale({
  required bool demoMode,
  required String? langParam,
  required String settingLanguage,
  required bool hasStoredLanguage,
}) {
  if (hasStoredLanguage) {
    return Locale(settingLanguage);
  }
  return demoMode && (langParam == 'de' || langParam == 'en')
      ? Locale(langParam!)
      : const Locale('de');
}

class AppScope extends StatefulWidget {
  const AppScope({super.key, this.store, this.consent, this.locale});

  final LocalStore? store;
  final ConsentController? consent;
  final LocaleController? locale;

  @override
  State<AppScope> createState() => _AppScopeState();
}

class _AppScopeState extends State<AppScope> {
  final ProfileStoreFactory profileFactory = ProfileStoreFactory();
  LocalStore? _store;
  ConsentController? _consent;
  LocaleController? _locale;
  TalkController? _activeTalk;
  Object? _storeError;
  PersonalProfileStore? _training;
  String _pseudonym = 'unknown';


  LocalStore get store => _store ?? (throw StateError('store not ready'));
  ConsentController get consent => _consent ?? (throw StateError('store not ready'));
  LocaleController get locale => _locale ?? (throw StateError('store not ready'));

  GoRouter? _router;
  GoRouter get router => _router ??= _buildRouter();

  @override
  void initState() {
    super.initState();
    _initStore();
  }

  Future<void> _initStore() async {
    try {
      final opened = widget.store ?? await profileFactory.open();
      if (!mounted) return;
      setState(() {
        _store = opened;
        _consent = widget.consent ?? ConsentController(opened);
        _locale = widget.locale ?? LocaleController(opened);
        // Synchronous memory fallback first: no route ever waits on the
        // SQLCipher open. Upgraded below when the encrypted store opens.
        _training = MemoryTrainingStore();
      });
      await _locale!.load();
      _locale!.addListener(_onLocaleChanged);
      // Training store: separate SQLCipher DB, same key as the profile DB.
      // Falls back to the in-memory store when SQLCipher cannot open
      // (tests, web, missing native libs) — nothing persists then.
      try {
        // Same generated key the profile factory used (never a hard-coded
        // fallback); a stale-key database is deleted once and recreated.
        final training = await SqlcipherTrainingStore.openResilient(
          dbPath: 'unison_profile',
          key: profileFactory.lastKey!,
        );
        _training = training;
      } on Exception {
        _training = MemoryTrainingStore();
      }
      final deviceToken = await opened.setting('device_token');
      _pseudonym = deviceToken == null ? 'unknown' : deviceToken.substring(0, 16);
    } catch (e) {
      if (mounted) setState(() => _storeError = e);
    }
  }

  @override
  void dispose() {
    _locale?.removeListener(_onLocaleChanged);
    super.dispose();
  }

  void _onLocaleChanged() {
    if (mounted) setState(() {});
  }

  Locale? get _localeOrNull => resolveStartLocale(
        demoMode: kDemoMode,
        langParam: Uri.base.queryParameters['lang'],
        settingLanguage: locale.language,
        hasStoredLanguage: locale.hasStoredLanguage,
      );

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => _root()),
        GoRoute(path: '/words', builder: (context, state) => GlossaryScreen(store: store)),
        GoRoute(
          path: '/settings',
          builder: (context, state) => SettingsScreen(
              store: store,
              consent: consent,
              locale: locale,
              authService: _authService(),
              profileStore: _training!,
              pseudonym: _pseudonym),
        ),
        GoRoute(path: '/talk', builder: (context, state) => _talk(state)),
        GoRoute(
          path: '/result',
          builder: (context, state) {
            final talk = _activeTalk!;
            final result = talk.result!;
            final mode = switch (talk.outputMode) {
              'direct' => OutputMode.direct,
              'display' => OutputMode.displayOnly,
              _ => OutputMode.review, // mode 2 is the default (Z-06)
            };
            return ResultScreen(
              result: result,
              mode: mode,
              onSpeak: (text) async {
                // v2.1 round trip: synthesize only after the user confirmed.
                await talk.synthesize(text);
                // Playback integration lands with the platform audio phase.
              },
              onCancel: () => router.pop(),
              onBack: () => router.pop(),
            );
          },
        ),
      ],
    );
  }

  Widget _root() => HomeShell(store: store, consent: consent, locale: locale);

  AuthService _authService() => AuthService(baseUrl: 'http://$defaultServerHost');



  /// Reads the stored output mode into the controller before the Talk screen
  /// mounts (Z-06); review is the default when nothing is stored. Demo query
  /// hooks are inert in normal builds (resolveDemoTalkOptions returns
  /// defaults when demoMode is false).
  Future<TalkController> _makeTalkController(GoRouterState state) async {
    final options = resolveDemoTalkOptions(
      demoMode: kDemoMode,
      demo: state.uri.queryParameters['demo'],
    );
    final controller = defaultTalkController(
      cloudConsent: options.forceOffline ? false : consent.cloudAllowed,
      simulateError: options.simulateError,
    );
    controller.outputMode = await store.setting('output_mode') ?? 'review';
    _activeTalk = controller;
    return controller;
  }

  Widget _talk(GoRouterState state) {
    return FutureBuilder<TalkController>(
      future: _makeTalkController(state),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return TalkScreen(
          controller: snapshot.data!,
          onResult: () {
            if (snapshot.data!.result == null) return;
            // Push via the router reference: the captured builder context is
            // not guaranteed to resolve GoRouter after route rebuilds.
            router.push('/result');
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_store == null) {
      return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    }
    return MaterialApp.router(
      theme: AppTheme.light(),
      locale: _localeOrNull,
      routerConfig: router,
      // DEMO_MODE: the app's video splash relies on video_player, whose web
      // path does not initialise in this build (silent fallback to the static
      // logo). The showcase page plays the intro video instead, so the demo
      // skips the in-app splash entirely.
      builder: (context, child) => kDemoMode
          ? (child ?? const SizedBox.shrink())
          : IntroSplash(child: child ?? const SizedBox.shrink()),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('de'), Locale('en')],
    );
  }
}
