import '../services/local_store.dart';

/// UI language: 'de', 'en' or 'system'. Default is German regardless of the
/// browser/device locale (German is the app's primary language; the
/// German is the primary audience). Recognition and speech output
/// remain German-only (product decision v1.0.1).
class LocaleController {
  LocaleController(this._store);

  final LocalStore _store;
  String _language = 'de';

  /// True once a language was explicitly stored (a real Settings choice,
  /// distinct from the German default).
  bool _hasStoredLanguage = false;
  bool get hasStoredLanguage => _hasStoredLanguage;
  final List<void Function()> _listeners = [];

  String get language => _language;

  void addListener(void Function() listener) => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);

  Future<void> load() async {
    final stored = await _store.setting('ui_language');
    if (stored == 'de' || stored == 'en' || stored == 'system') {
      _language = stored!;
      _hasStoredLanguage = true;
    }
    _notify();
  }

  /// Adopts a language WITHOUT storing it — used by the demo pages' ?lang=
  /// starting default. The Settings control then shows the effective
  /// language, and an explicit choice (setLanguage) still wins and persists.
  void adoptLanguage(String language) {
    _language = language;
    _notify();
  }

  Future<void> setLanguage(String language) async {
    assert(['system', 'de', 'en'].contains(language));
    _language = language;
    _hasStoredLanguage = true;
    await _store.setSetting('ui_language', language);
    _notify();
  }

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}
