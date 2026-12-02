import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/scan_service.dart';
import 'package:revolta/main.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/screens/result_screen.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/theme.dart';

/// Renders at a small phone size so layout overflows fail the test.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(320 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(WidgetTester tester) async {
  final wallet = Wallet();
  await tester.pumpWidget(
    RetornaApp(
      wallet: wallet,
      scanService: ScanService(
        catalog: Catalog(),
        contributions: MemoryContributions(),
        wallet: wallet,
      ),
    ),
  );
}

/// Valid check digit, in neither the bundled list nor the shared database.
const newCode = '5601234000016';

/// Answers the "Product not found" form and taps Add product.
Future<void> addProduct(
  WidgetTester tester, {
  String liters = '0,33',
  String type = 'Can',
  String material = 'Metal',
  String symbol = 'Yes',
}) async {
  Future<void> scrollTo(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  final name = find.widgetWithText(TextFormField, 'Name');
  await scrollTo(name);
  await tester.enterText(name, 'Cola lata 33 cl');
  final capacity = find.widgetWithText(TextFormField, 'Capacity (litres)');
  await scrollTo(capacity);
  await tester.enterText(capacity, liters);
  for (final choice in [type, material, symbol]) {
    await scrollTo(find.text(choice));
    await tester.tap(find.text(choice));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Add product'));
  await tester.pumpAndSettle();
}

/// From a result or the form, back to the wallet.
Future<void> backToWallet(WidgetTester tester) async {
  await tester.tap(find.text('Scan next'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Close'));
  await tester.pumpAndSettle();
}

/// From the wallet, types [code] in the scanner and opens its result.
Future<void> scanByTyping(WidgetTester tester, String code) async {
  await tester.tap(find.text('Scan a container'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Type the code instead'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), code);
  await tester.pump();
  await tester.tap(find.text('Check code'));
  await tester.pumpAndSettle();
}

const emptyText =
    'Nothing scanned yet. Scan your first bottle or can to start.';

Future<void> pumpResult(WidgetTester tester, ScanResult result) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: ResultScreen(result: result, wallet: Wallet()),
    ),
  );
}

void main() {
  testWidgets('a fresh wallet is empty and cannot be reset', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);

    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('€0.00'), findsOneWidget);
    expect(find.text('0 containers · €0.10 each'), findsOneWidget);
    expect(find.text(emptyText), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);
    expect(find.text('Scan a container'), findsOneWidget);
    final reset = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Reset'),
    );
    expect(reset.enabled, isFalse);
  });

  testWidgets('typing a known code opens the Volta result', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '5601163108715');

    expect(find.text('Volta container'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    expect(find.text('Scan a bottle or can'), findsOneWidget);
  });

  testWidgets('Undo removes the scan just made', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '5601163108715');

    expect(find.text('+€0.10'), findsOneWidget);
    expect(find.text('added to your wallet · now €0.10'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('€0.00'), findsOneWidget);
    expect(find.text(emptyText), findsOneWidget);
  });

  testWidgets('a scan shows in the wallet until Reset moves it to returned', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '5601163108715');
    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('1 container · €0.10 each'), findsOneWidget);
    expect(find.text('+€0.10'), findsOneWidget);

    // Cancel leaves the wallet as it was.
    await tester.tap(find.widgetWithText(TextButton, 'Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Reset').last);
    await tester.pumpAndSettle();

    expect(find.text('€0.00'), findsOneWidget);
    expect(find.text('0 containers · €0.10 each'), findsOneWidget);
    expect(find.text('€0.10 returned all time'), findsOneWidget);
    expect(find.text(emptyText), findsOneWidget);
  });

  testWidgets('not-Volta result renders', (tester) async {
    usePhoneSize(tester);
    await pumpResult(
      tester,
      const NotVoltaResult(
        Product(
          ean: '5601234000054',
          name: 'Vinho tinto 75 cl',
          material: ContainerMaterial.glass,
          volumeLiters: 0.75,
          depositCents: 0,
        ),
      ),
    );

    expect(find.text('Not a Volta container'), findsOneWidget);
    expect(find.text('Vinho tinto 75 cl'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('a 6-pack credits its whole deposit, not-Volta credits nothing', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);

    await scanByTyping(tester, '5601163002716'); // Luso 7 L: no deposit
    expect(find.text('Not a Volta container'), findsOneWidget);
    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('€0.00'), findsOneWidget);

    await scanByTyping(tester, '5601163101129'); // Luso pack of 6
    expect(find.text('+€0.60'), findsOneWidget);
    expect(find.text('added to your wallet · now €0.60'), findsOneWidget);
    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('€0.60'), findsOneWidget);
    expect(find.text('6 containers · €0.10 each'), findsOneWidget);
    expect(find.text('+€0.60'), findsOneWidget);
  });

  testWidgets('unknown product result renders', (tester) async {
    usePhoneSize(tester);
    await pumpResult(tester, const UnknownProductResult('1234567890123'));

    expect(find.text('Product not found'), findsOneWidget);
    expect(find.text('EAN 1234567890123'), findsOneWidget);
  });

  testWidgets('a valid unknown code is described once, then credited', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, newCode);

    expect(find.text('Product not found'), findsOneWidget);
    expect(find.text('EAN $newCode'), findsOneWidget);
    expect(find.textContaining('shared with everyone'), findsOneWidget);
    expect(find.text('Volta container'), findsNothing);

    await addProduct(tester);
    expect(find.text('Volta container'), findsOneWidget);
    expect(find.text('+€0.10'), findsOneWidget);
    expect(find.text('added to your wallet · now €0.10'), findsOneWidget);

    await backToWallet(tester);
    await scanByTyping(tester, newCode);
    expect(find.text('Add product'), findsNothing);
    expect(find.text('Volta container'), findsOneWidget);
    expect(find.text('added to your wallet · now €0.20'), findsOneWidget);
  });

  testWidgets('a described product without the symbol is not Volta', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, newCode);
    await addProduct(tester, symbol: 'No');

    expect(find.text('Not a Volta container'), findsOneWidget);
    expect(
      find.textContaining("It doesn't show the Volta symbol"),
      findsOneWidget,
    );
    await backToWallet(tester);
    expect(find.text('€0.00'), findsOneWidget);
  });

  testWidgets('a described carton is not Volta', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, newCode);
    await addProduct(tester, type: 'Carton', material: 'Plastic');

    expect(find.text('Not a Volta container'), findsOneWidget);
    expect(
      find.textContaining('Volta only takes bottles and cans, not cartons.'),
      findsOneWidget,
    );
  });

  testWidgets('the form says what is missing and stays open', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, newCode);

    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the name'), findsOneWidget);
    expect(find.text('Enter litres, e.g. 0.33'), findsOneWidget);
    expect(find.text('Choose one'), findsNWidgets(3));

    // 330 typed as millilitres.
    await addProduct(tester, liters: '330');
    expect(find.text('Enter the name'), findsNothing);
    expect(find.text('Choose one'), findsNothing);
    expect(find.text('Enter litres, e.g. 0.33'), findsOneWidget);
    expect(find.text('Add product'), findsOneWidget);

    await backToWallet(tester);
    expect(find.text('€0.00'), findsOneWidget);
  });

  testWidgets('leaving the form saves nothing', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, newCode);

    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    expect(find.text('Scan a bottle or can'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('€0.00'), findsOneWidget);

    await scanByTyping(tester, newCode);
    expect(find.text('Add product'), findsOneWidget);
  });

  testWidgets('Undo after adding a product keeps the shared entry', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, newCode);
    await addProduct(tester);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('€0.00'), findsOneWidget);

    await scanByTyping(tester, newCode);
    expect(find.text('Add product'), findsNothing);
    expect(find.text('Volta container'), findsOneWidget);
  });

  testWidgets('an invalid code is not found and not asked about', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '1234567890123');

    expect(find.text('Product not found'), findsOneWidget);
    expect(find.textContaining("isn't a valid barcode"), findsOneWidget);
    expect(find.text('Add product'), findsNothing);
  });
}
