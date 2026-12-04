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
    expect(find.text('6 containers'), findsOneWidget);
    expect(find.text('2 containers'), findsOneWidget);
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
    expect(find.text('6 embalagens'), findsOneWidget);
    expect(find.text('2 embalagens'), findsOneWidget);
    expect(find.textContaining('· em casa'), findsOneWidget);
    expect(find.textContaining('· devolvida'), findsNWidgets(2));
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
    expect(find.text('1 container'), findsOneWidget);
  });
}
