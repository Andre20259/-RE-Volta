import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The language and theme picked in Settings. Kept on the device once [load]
/// has run; before that changes only live in memory.
class Settings extends ChangeNotifier {
  static const _themeKey = 'themeMode';
  static const _languageKey = 'languageCode';

  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale;
  SharedPreferences? _prefs;

  /// [ThemeMode.system] until the person picks light or dark.
  ThemeMode get themeMode => _themeMode;

  /// null follows the phone; otherwise Locale('en') or Locale('pt').
  Locale? get locale => _locale;

  /// Reads the saved choices. Missing, unknown or wrong-typed values fall back
  /// to following the phone.
  Future<void> load() async {
    final SharedPreferences prefs;
    try {
      prefs = _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      // Settings must never stop the app from starting: keep the defaults.
      debugPrint('Settings: could not open saved settings: $e');
      return;
    }
    // get, not getString: a value of the wrong type must not throw.
    _themeMode = _themeFrom(prefs.get(_themeKey));
    _locale = _localeFrom(prefs.get(_languageKey));
    notifyListeners();
  }

  /// {'themeMode': 'system'|'light'|'dark', 'languageCode': 'en'|'pt'|null}
  Map<String, Object?> toJson() => {
    'themeMode': _themeMode.name,
    'languageCode': _locale?.languageCode,
  };

  /// Takes the choices in [json] from [toJson], read as leniently as [load];
  /// saved if [load] has run.
  void restore(Map<String, Object?> json) {
    setThemeMode(_themeFrom(json['themeMode']));
    setLocale(_localeFrom(json['languageCode']));
  }

  // Missing, unknown or wrong-typed values follow the phone.
  static ThemeMode _themeFrom(Object? name) =>
      ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;

  static Locale? _localeFrom(Object? code) =>
      code == 'en' || code == 'pt' ? Locale(code as String) : null;

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
    _prefs?.setString(_themeKey, mode.name);
  }

  /// null goes back to following the phone and forgets the saved language.
  void setLocale(Locale? locale) {
    _locale = locale;
    notifyListeners();
    if (locale == null) {
      _prefs?.remove(_languageKey);
    } else {
      _prefs?.setString(_languageKey, locale.languageCode);
    }
  }
}
