import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/scan_service.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/main.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/screens/history_screen.dart';
import 'package:revolta/state/account_sync.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/theme.dart';

const bottle = Product(
  ean: '5601163108715',
  name: 'Luso Fruta 1 L',
  material: ContainerMaterial.plastic,
  volumeLiters: 1,
  depositCents: 10,
);

const sixPack = Product(
  ean: '5601163101129',
  name: 'Luso pack 6',
  material: ContainerMaterial.plastic,
  volumeLiters: 0.5,
  depositCents: 60,
);

Scan scanOf(Product p) =>
    Scan(product: p, scannedAt: DateTime.now(), depositCents: p.depositCents);

/// Small phone, so an overflow fails the test.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(320 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> pumpHistory(
  WidgetTester tester,
  Wallet wallet, {
  Locale? locale,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildTheme(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: HistoryScreen(wallet: wallet),
  ),
);

Future<void> scrollToEnd(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, -2000));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('returned containers stay, products are ranked', (tester) async {
    usePhoneSize(tester);
    final wallet = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(bottle))
      ..reset()
      ..add(scanOf(sixPack));
    await pumpHistory(tester, wallet);

    expect(
      find.text('8 containers scanned · €0.80 in deposits'),
      findsOneWidget,
    );
    expect(find.text('MOST CONSUMED'), findsOneWidget);
    expect(find.text('×6'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    await scrollToEnd(tester); // the rows are built as they scroll in
    expect(find.textContaining('· at home'), findsOneWidget);
    expect(find.textContaining('· returned'), findsNWidgets(2));
  });

  testWidgets('the history in Portuguese', (tester) async {
    usePhoneSize(tester);
    final wallet = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(bottle))
      ..reset()
      ..add(scanOf(sixPack));
    await pumpHistory(tester, wallet, locale: const Locale('pt'));

    expect(
      find.text('8 embalagens lidas · 0,80\u00a0€ em depósitos'),
      findsOneWidget,
    );
    expect(find.text('MAIS CONSUMIDOS'), findsOneWidget);
    expect(find.text('×6'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    await scrollToEnd(tester);
    expect(find.textContaining('· em casa'), findsOneWidget);
    expect(find.textContaining('· devolvida'), findsNWidgets(2));
  });

  /// Cola 4 containers, Pepsi 3, Fanta 2, Sumol 1.
  Wallet fourDrinks() {
    final wallet = Wallet();
    for (final (i, (name, times)) in [
      ('Cola', 4),
      ('Pepsi', 3),
      ('Fanta', 2),
      ('Sumol', 1),
    ].indexed) {
      final drink = Product(
        ean: '560000000000$i',
        name: name,
        material: ContainerMaterial.metal,
        volumeLiters: 0.33,
        depositCents: 10,
      );
      for (var n = 0; n < times; n++) {
        wallet.add(scanOf(drink));
      }
    }
    return wallet;
  }

  double x(WidgetTester tester, String text) =>
      tester.getCenter(find.text(text)).dx;
  double y(WidgetTester tester, String text) =>
      tester.getCenter(find.text(text)).dy;

  testWidgets('the podium has the top three: silver, gold, bronze, gold '
      'tallest', (tester) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    await pumpHistory(tester, fourDrinks());

    expect(find.text('×1'), findsNothing); // Sumol, fourth
    expect(x(tester, '×3'), lessThan(x(tester, '×4')));
    expect(x(tester, '×4'), lessThan(x(tester, '×2')));
    // The steps share a floor, so a taller step's number sits higher.
    expect(y(tester, '1'), lessThan(y(tester, '2')));
    expect(y(tester, '2'), lessThan(y(tester, '3')));
    for (final read in [
      'Gold.*Cola.*4 containers',
      'Silver.*Pepsi.*3 containers',
      'Bronze.*Fanta.*2 containers',
    ]) {
      expect(
        find.bySemanticsLabel(RegExp(read, dotAll: true)),
        findsOneWidget,
        reason: read,
      );
    }
    semantics.dispose();
  });

  testWidgets('with one product, gold stands alone in the middle', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpHistory(tester, Wallet()..add(scanOf(bottle)));
    expect(find.text('2'), findsNothing);
    expect(find.text('3'), findsNothing);
    expect(x(tester, '1'), moreOrLessEquals(160, epsilon: 0.5));
  });

  testWidgets('Portuguese: the podium fits at 320×640 with double text', (
    tester,
  ) async {
    usePhoneSize(tester);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await pumpHistory(tester, fourDrinks(), locale: const Locale('pt'));
    expect(find.text('MAIS CONSUMIDOS'), findsOneWidget);
    expect(y(tester, '1'), lessThan(y(tester, '2')));
    expect(y(tester, '2'), lessThan(y(tester, '3')));
  });

  testWidgets('an empty history says so', (tester) async {
    usePhoneSize(tester);
    await pumpHistory(tester, Wallet());
    expect(
      find.text(
        'Nothing scanned yet. Your containers stay here after you return '
        'them.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the wallet opens the history once something was scanned', (
    tester,
  ) async {
    usePhoneSize(tester);
    final wallet = Wallet();
    final settings = Settings();
    await tester.pumpWidget(
      RetornaApp(
        settings: settings,
        wallet: wallet,
        scanService: ScanService(
          catalog: Catalog(),
          contributions: MemoryContributions(),
          wallet: wallet,
          suggest: (_) async => null,
        ),
        sync: AccountSync(account: null, wallet: wallet, settings: settings),
      ),
    );
    expect(find.text('History and statistics'), findsNothing);

    wallet
      ..add(scanOf(bottle))
      ..reset(); // still listed after Reset
    await tester.pump();
    final button = find.text('History and statistics');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('History'), findsOneWidget);
    expect(find.text('×1'), findsOneWidget);
  });
}
