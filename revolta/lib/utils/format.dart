import 'package:intl/intl.dart';

import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/product.dart';

/// 230 → "€2.30" in English, "2,30 €" in Portuguese.
String formatEuros(int cents, AppLocalizations l) =>
    l.euros(NumberFormat('0.00', l.localeName).format(cents / 100));

/// 1.5 → "1.5 L", 0.75 → "0.75 L", 2.0 → "2 L" ("1,5 L" in Portuguese).
String formatLiters(double liters, AppLocalizations l) =>
    '${NumberFormat('0.##', l.localeName).format(liters)} L';

/// "Today, 14:02", "Yesterday", "19 Oct", or "19 Oct 2025" for another year.
String formatScanTime(DateTime time, AppLocalizations l, {DateTime? now}) {
  now ??= DateTime.now();
  if (_sameDay(time, now)) {
    return l.scanTimeToday(DateFormat('HH:mm', l.localeName).format(time));
  }
  if (_sameDay(time, DateTime(now.year, now.month, now.day - 1))) {
    return l.scanTimeYesterday;
  }
  // The history keeps scans for years.
  final pattern = time.year == now.year ? 'd MMM' : 'd MMM y';
  return DateFormat(pattern, l.localeName).format(time);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Shown on tags and the form, e.g. "Plastic".
String materialLabel(ContainerMaterial m, AppLocalizations l) => switch (m) {
  ContainerMaterial.plastic => l.materialPlastic,
  ContainerMaterial.metal => l.materialMetal,
  ContainerMaterial.glass => l.materialGlass,
  ContainerMaterial.other => l.materialOther,
};

/// Short word in the wallet list, e.g. "can".
String materialShortLabel(ContainerMaterial m, AppLocalizations l) =>
    switch (m) {
      ContainerMaterial.plastic => l.materialPlasticShort,
      ContainerMaterial.metal => l.materialMetalShort,
      ContainerMaterial.glass => l.materialGlassShort,
      ContainerMaterial.other => l.materialOtherShort,
    };

/// Form choices, e.g. "Can".
String containerTypeLabel(ContainerType t, AppLocalizations l) => switch (t) {
  ContainerType.can => l.typeCan,
  ContainerType.carton => l.typeCarton,
  ContainerType.bottle => l.typeBottle,
};
