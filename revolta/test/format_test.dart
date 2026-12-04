import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/utils/format.dart';

void main() {
  final now = DateTime(2026, 12, 2, 15);
  final en = lookupAppLocalizations(const Locale('en'));
  final pt = lookupAppLocalizations(const Locale('pt'));

  setUpAll(initializeDateFormatting);

  test('scan times: today, yesterday, this year, another year', () {
    expect(
      formatScanTime(DateTime(2026, 12, 2, 9, 5), en, now: now),
      'Today, 09:05',
    );
    expect(
      formatScanTime(DateTime(2026, 12, 1, 20), en, now: now),
      'Yesterday',
    );
    expect(formatScanTime(DateTime(2026, 10, 19), en, now: now), '19 Oct');
    // The history keeps scans for years, so older ones show their year.
    expect(formatScanTime(DateTime(2025, 10, 19), en, now: now), '19 Oct 2025');
  });

  test('scan times in Portuguese', () {
    expect(
      formatScanTime(DateTime(2026, 12, 2, 9, 5), pt, now: now),
      'Hoje, 09:05',
    );
    expect(formatScanTime(DateTime(2026, 12, 1, 20), pt, now: now), 'Ontem');
    expect(formatScanTime(DateTime(2026, 10, 19), pt, now: now), '19 out.');
    expect(
      formatScanTime(DateTime(2025, 10, 19), pt, now: now),
      '19 out. 2025',
    );
  });

  test('money: € before in English, after with a no-break space in pt', () {
    expect(formatEuros(0, en), '€0.00');
    expect(formatEuros(230, en), '€2.30');
    expect(formatEuros(0, pt), '0,00 €');
    expect(formatEuros(230, pt), '2,30 €');
  });

  test('litres drop trailing zeros, with the local decimal mark', () {
    expect(formatLiters(1.5, en), '1.5 L');
    expect(formatLiters(0.75, en), '0.75 L');
    expect(formatLiters(2, en), '2 L');
    expect(formatLiters(1.5, pt), '1,5 L');
    expect(formatLiters(0.75, pt), '0,75 L');
    expect(formatLiters(2, pt), '2 L');
    expect(formatLiters(0.333, pt), '0,33 L');
  });
}
