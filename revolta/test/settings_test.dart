import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/state/settings.dart';

Future<Settings> loaded() async {
  final s = Settings();
  await s.load();
  return s;
}

void main() {
  test('nothing saved follows the phone', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await loaded();
    expect(s.themeMode, ThemeMode.system);
    expect(s.locale, isNull);
  });

  test('setters notify at once and are read back after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await loaded();
    var notified = 0;
    s.addListener(() => notified++);
    s.setThemeMode(ThemeMode.dark);
    expect(s.themeMode, ThemeMode.dark);
    expect(notified, 1);
    s.setLocale(const Locale('pt'));
    expect(s.locale, const Locale('pt'));
    expect(notified, 2);

    final again = await loaded();
    expect(again.themeMode, ThemeMode.dark);
    expect(again.locale, const Locale('pt'));
  });

  test('the last of several quick changes is the one saved', () async {
    SharedPreferences.setMockInitialValues({});
    await loaded()
      ..setThemeMode(ThemeMode.dark)
      ..setThemeMode(ThemeMode.light)
      ..setLocale(const Locale('pt'))
      ..setLocale(const Locale('en'));
    final again = await loaded();
    expect(again.themeMode, ThemeMode.light);
    expect(again.locale, const Locale('en'));
  });

  test('going back to the phone language removes the saved key', () async {
    SharedPreferences.setMockInitialValues({'languageCode': 'pt'});
    final s = await loaded();
    expect(s.locale, const Locale('pt'));
    s.setLocale(null);
    expect(s.locale, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('languageCode'), isFalse);
    expect((await loaded()).locale, isNull);
  });

  test('unknown values fall back to following the phone', () async {
    SharedPreferences.setMockInitialValues({
      'themeMode': 'purple',
      'languageCode': 'fr',
    });
    final s = await loaded();
    expect(s.themeMode, ThemeMode.system);
    expect(s.locale, isNull);
  });

  test('wrong-typed values fall back without throwing', () async {
    SharedPreferences.setMockInitialValues({'themeMode': 2, 'languageCode': 7});
    final s = await loaded();
    expect(s.themeMode, ThemeMode.system);
    expect(s.locale, isNull);
  });

  test('settings changes leave the saved wallet untouched', () async {
    const wallet = '{"history":[],"atHome":0,"returnedCents":30}';
    SharedPreferences.setMockInitialValues({'wallet': wallet});
    await loaded()
      ..setThemeMode(ThemeMode.dark)
      ..setLocale(const Locale('pt'))
      ..setLocale(null)
      ..markTourSeen(Tour.wallet)
      ..resetTours();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('wallet'), wallet);
  });

  Iterable<Tour> due(Settings s) => Tour.values.where((t) => !s.tourSeen(t));

  test('with nothing saved every tour is due after load', () async {
    SharedPreferences.setMockInitialValues({});
    expect(due(await loaded()), Tour.values);
  });

  test(
    'a marked tour stays seen after a restart, the others stay due',
    () async {
      SharedPreferences.setMockInitialValues({});
      final s = await loaded();
      s.markTourSeen(Tour.scanner);
      expect(s.tourSeen(Tour.scanner), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('scannerTourSeen'), isTrue);
      final again = await loaded();
      expect(again.tourSeen(Tour.scanner), isTrue);
      expect(due(again), Tour.values.where((t) => t != Tour.scanner));
    },
  );

  test('resetTours makes every tour due and forgets the saved flags', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await loaded();
    for (final t in Tour.values) {
      s.markTourSeen(t);
    }
    expect(due(s), isEmpty);
    s.resetTours();
    expect(due(s), Tour.values);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.endsWith('TourSeen')), isEmpty);
    expect(due(await loaded()), Tour.values);
  });

  test('the tour flags stay on this phone and notify nothing', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await loaded();
    var notified = 0;
    s.addListener(() => notified++);
    s
      ..markTourSeen(Tour.wallet)
      ..markTourSeen(Tour.wallet)
      ..resetTours()
      ..markTourSeen(Tour.wallet);
    expect(notified, 0);
    expect(s.toJson().keys, ['themeMode', 'languageCode']);
    s.restore({
      'themeMode': 'light',
      'languageCode': 'en',
      'walletTourSeen': false,
    });
    expect(s.tourSeen(Tour.wallet), isTrue);
  });

  test('a wrong-typed tour flag shows the tour without throwing', () async {
    for (final value in <Object>['yes', 1]) {
      SharedPreferences.setMockInitialValues({'walletTourSeen': value});
      expect((await loaded()).tourSeen(Tour.wallet), isFalse, reason: '$value');
    }
  });

  test('the old walkthrough flag alone leaves every tour due', () async {
    SharedPreferences.setMockInitialValues({'onboardingSeen': true});
    expect(due(await loaded()), Tour.values);
  });

  test('toJson and restore round-trip the choices', () {
    final s = Settings()
      ..setThemeMode(ThemeMode.dark)
      ..setLocale(const Locale('pt'));
    expect(s.toJson(), {'themeMode': 'dark', 'languageCode': 'pt'});
    expect(Settings().toJson(), {'themeMode': 'system', 'languageCode': null});

    final copy = Settings();
    var notified = 0;
    copy.addListener(() => notified++);
    copy.restore(s.toJson());
    expect(notified, greaterThan(0));
    expect(copy.themeMode, ThemeMode.dark);
    expect(copy.locale, const Locale('pt'));
  });

  test('restore saves when loaded', () async {
    SharedPreferences.setMockInitialValues({});
    (await loaded()).restore({'themeMode': 'light', 'languageCode': 'en'});
    final again = await loaded();
    expect(again.themeMode, ThemeMode.light);
    expect(again.locale, const Locale('en'));
  });

  test('restoring unknown values follows the phone', () async {
    SharedPreferences.setMockInitialValues({
      'themeMode': 'dark',
      'languageCode': 'pt',
    });
    final s = await loaded();
    s.restore({'themeMode': 'purple', 'languageCode': 'fr'});
    expect(s.themeMode, ThemeMode.system);
    expect(s.locale, isNull);
    s
      ..setThemeMode(ThemeMode.dark)
      ..restore({'themeMode': 2, 'languageCode': 7});
    expect(s.themeMode, ThemeMode.system);
    expect(s.locale, isNull);
    final again = await loaded();
    expect(again.themeMode, ThemeMode.system);
    expect(again.locale, isNull);
  });

  test('an unloaded Settings changes in memory and saves nothing', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Settings()
      ..setThemeMode(ThemeMode.light)
      ..setLocale(const Locale('en'));
    expect(s.themeMode, ThemeMode.light);
    expect(s.locale, const Locale('en'));
    s.setLocale(null);
    expect(s.locale, isNull);
    expect(due(s), isEmpty);
    s.markTourSeen(Tour.form);
    expect(due(s), isEmpty);
    s.resetTours();
    expect(due(s), Tour.values);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });
}
