import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The coach-mark tours, each shown once per phone. Saved as `'<name>TourSeen'`
/// ('walletTourSeen', 'walletScansTourSeen', 'scannerTourSeen',
/// 'voltaTourSeen', 'notVoltaTourSeen', 'formTourSeen').
enum Tour { wallet, walletScans, scanner, volta, notVolta, form }

/// The language and theme picked in Settings, and which coach-mark tours were
/// seen. Kept on the device once [load] has run; before that changes only live
/// in memory. The tour flags stay on this phone: not in [toJson].
class Settings extends ChangeNotifier {
  static const _themeKey = 'themeMode';
  static const _languageKey = 'languageCode';

  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale;
  Set<Tour> _toursSeen = Tour.values.toSet();
  SharedPreferences? _prefs;

  /// [ThemeMode.system] until the person picks light or dark.
  ThemeMode get themeMode => _themeMode;

  /// null follows the phone; otherwise Locale('en') or Locale('pt').
  Locale? get locale => _locale;

  static String _tourKey(Tour tour) => '${tour.name}TourSeen';

  /// True once [tour] was finished or skipped on this phone. True for every tour
  /// before load() and when storage can't be opened (better skipped than shown
  /// on every launch). After load(), only a saved bool true counts.
  bool tourSeen(Tour tour) => _toursSeen.contains(tour);

  /// Sets it, and saves `'<name>TourSeen'` = true if load() has run.
  /// No notifyListeners: per-phone, and AccountSync backs up on every notify.
  /// Calling it twice is harmless.
  void markTourSeen(Tour tour) {
    _toursSeen.add(tour);
    _prefs?.setBool(_tourKey(tour), true);
  }

  /// Makes every tour due again (How the app works). Removes the saved keys if
  /// load() has run. No notifyListeners.
  void resetTours() {
    _toursSeen.clear();
    for (final tour in Tour.values) {
      _prefs?.remove(_tourKey(tour));
    }
  }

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
    _toursSeen = {
      for (final tour in Tour.values)
        if (prefs.get(_tourKey(tour)) == true) tour,
    };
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
