import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/data/account.dart';
import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/scan_service.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/main.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/screens/product_form_screen.dart';
import 'package:revolta/screens/result_screen.dart';
import 'package:revolta/state/account_sync.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/tampinha.dart';
import 'package:revolta/theme.dart';

/// Renders at a small phone size so layout overflows fail the test.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(320 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(
  WidgetTester tester, {
  ProductSuggestion? suggestion,
  Future<ProductSuggestion?> Function(String ean)? suggest,
  Settings? settings,
  Wallet? wallet,
  Account? account,
}) async {
  wallet ??= Wallet();
  settings ??= Settings();
  await tester.pumpWidget(
    RetornaApp(
      settings: settings,
      wallet: wallet,
      sync: AccountSync(account: account, wallet: wallet, settings: settings),
      scanService: ScanService(
        catalog: Catalog(),
        contributions: MemoryContributions(),
        wallet: wallet,
        // No real Open Food Facts in tests.
        suggest: suggest ?? (_) async => suggestion,
      ),
    ),
  );
}

/// Settings loaded from a phone that saved [saved]: every tour without its
/// `'<name>TourSeen'` key is due. pumpApp's unloaded Settings counts every tour
/// as seen.
Future<Settings> firstLaunch([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final settings = Settings();
  await settings.load();
  return settings;
}

/// [finder] inside the coach mark showing now (the page behind has its own
/// copy of labels like "Scan a container").
Finder inTourCard(Finder finder) =>
    find.descendant(of: find.byType(BlockSemantics), matching: finder);

/// Steps through the coach-mark tour on screen: each title in order, with its
/// body if [bodies] has one, Skip and Next on every step but the last, Done
/// alone on the last.
Future<void> walkTour(
  WidgetTester tester,
  List<String> titles, {
  List<String> bodies = const [],
  bool pt = false,
}) async {
  final (skip, next, done) = pt
      ? ('Saltar', 'Seguinte', 'Concluir')
      : ('Skip', 'Next', 'Done');
  for (final (i, title) in titles.indexed) {
    final last = i == titles.length - 1;
    expect(inTourCard(find.text(title)), findsOneWidget, reason: title);
    if (i < bodies.length) {
      expect(inTourCard(find.text(bodies[i])), findsOneWidget);
    }
    expect(find.text(skip), last ? findsNothing : findsOneWidget);
    expect(find.text(next), last ? findsNothing : findsOneWidget);
    expect(find.text(done), last ? findsOneWidget : findsNothing);
    // tapVisible: with large text the card scrolls.
    await tapVisible(tester, find.text(last ? done : next));
  }
  expect(inTourCard(find.text(titles.last)), findsNothing);
  expect(find.text(done), findsNothing);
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
Future<void> backToWallet(WidgetTester tester, {bool pt = false}) async {
  await tester.tap(find.text(pt ? 'Ler a próxima' : 'Scan next'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(pt ? 'Fechar' : 'Close'));
  await tester.pumpAndSettle();
}

/// From the wallet, types [code] in the scanner and opens its result.
Future<void> scanByTyping(
  WidgetTester tester,
  String code, {
  bool pt = false,
}) async {
  await tester.tap(find.text(pt ? 'Ler uma embalagem' : 'Scan a container'));
  await tester.pumpAndSettle();
  await typeCode(tester, code, pt: pt);
}

/// From the scanner, types [code] and opens its result.
Future<void> typeCode(
  WidgetTester tester,
  String code, {
  bool pt = false,
}) async {
  await tester.tap(
    find.text(pt ? 'Escrever o código' : 'Type the code instead'),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), code);
  await tester.pump();
  // Scrolled to: with large text the sheet's button starts below the screen.
  await tapVisible(tester, find.text(pt ? 'Verificar código' : 'Check code'));
}

/// Scrolls [finder] into view and taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The top screen is dark and its text readable.
Future<void> expectDarkAndReadable(WidgetTester tester) async {
  final top = tester.element(find.byType(Scaffold).last);
  expect(Theme.of(top).brightness, Brightness.dark);
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Portuguese money, with the no-break space before €.
String ptEuros(String amount) => '$amount\u00a0€';

Finder tampinha(TampinhaMood mood) =>
    find.byWidgetPredicate((w) => w is Tampinha && w.mood == mood);

const emptyText =
    'Nothing scanned yet. Scan your first bottle or can to start.';

const luso = Product(
  ean: '5601163108715',
  name: 'Água com Sabor a Melancia Luso Fruta 1 L',
  material: ContainerMaterial.plastic,
  volumeLiters: 1,
  depositCents: 10,
);

const lusoPack = Product(
  ean: '5601163101129',
  name: 'Água Luso Pack 6',
  material: ContainerMaterial.plastic,
  volumeLiters: 1.5,
  depositCents: 60,
);

Scan scanOf(Product product) => Scan(
  product: product,
  scannedAt: DateTime.now(),
  depositCents: product.depositCents,
);

/// An account whose backup has a 6-pack at home (€0.60) and €0.30 returned.
MemoryAccount accountWithOtherWallet() {
  final other = Wallet()
    ..add(scanOf(luso))
    ..add(scanOf(luso))
    ..add(scanOf(luso))
    ..reset()
    ..add(scanOf(lusoPack));
  return MemoryAccount(
    backup: {
      'wallet': other.toJsonString(),
      ...Settings().toJson(),
      'updatedAt': 1,
    },
  );
}

/// From the wallet, opens Settings and scrolls to the account section.
Future<void> openAccountSection(WidgetTester tester, {bool pt = false}) async {
  await tester.tap(find.byTooltip(pt ? 'Definições' : 'Settings'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(
    find.text(pt ? 'Iniciar sessão com o Google' : 'Sign in with Google'),
  );
  await tester.pumpAndSettle();
}

/// Taps [button] and waits for the which-wallet question. Not pumpAndSettle:
/// the sign-in button's spinner keeps turning behind the dialog.
Future<void> signInUntilAsked(WidgetTester tester, String button) async {
  await tester.tap(find.text(button));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// One screen on its own, in the app's themes and languages.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget home, {
  ThemeMode themeMode = ThemeMode.light,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

Future<void> pumpResult(
  WidgetTester tester,
  ScanResult result, {
  ThemeMode themeMode = ThemeMode.light,
}) => pumpScreen(
  tester,
  ResultScreen(result: result, wallet: Wallet(), settings: Settings()),
  themeMode: themeMode,
);

void main() {
  testWidgets('Open Food Facts pre-fills the form, the symbol is still asked', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(
      tester,
      suggestion: const ProductSuggestion(
        name: 'Pepsi',
        liters: 0.33,
        type: ContainerType.can,
        material: ContainerMaterial.metal,
      ),
    );
    await scanByTyping(tester, newCode);

    expect(
      find.text('Filled in from Open Food Facts. Check it before adding.'),
      findsOneWidget,
    );
    expect(find.text('Pepsi'), findsOneWidget);
    expect(find.text('0.33'), findsOneWidget);

    // Only the symbol is left to answer.
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Choose one'), findsOneWidget);
    await tester.ensureVisible(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Volta container'), findsOneWidget);
    expect(find.text('+€0.10'), findsOneWidget);
  });

  testWidgets('a fresh wallet is empty, with nothing to return', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);

    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('€0.00'), findsOneWidget);
    expect(find.text('0 containers · €0.10 each'), findsOneWidget);
    expect(find.text(emptyText), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);
    expect(find.text('Scan a container'), findsOneWidget);
    expect(tampinha(TampinhaMood.hello), findsOneWidget);
    expect(find.text('I returned them'), findsNothing);
  });

  testWidgets('typing a known code opens the Volta result', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '5601163108715');

    expect(find.text('Volta container'), findsOneWidget);
    expect(tampinha(TampinhaMood.happy), findsOneWidget);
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

  testWidgets('a scan shows in the wallet until it is returned', (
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

    // "Not yet" leaves the wallet as it was.
    await tester.tap(find.text('I returned them'));
    await tester.pumpAndSettle();
    expect(find.text('Returned your containers?'), findsOneWidget);
    expect(find.textContaining('Your €0.10 moves to'), findsOneWidget);
    await tester.tap(find.text('Not yet'));
    await tester.pumpAndSettle();
    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);

    await tester.tap(find.text('I returned them'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, I returned them'));
    await tester.pumpAndSettle();

    expect(find.text('€0.00'), findsOneWidget);
    expect(find.text('0 containers · €0.10 each'), findsOneWidget);
    expect(find.text('€0.10 returned all time'), findsOneWidget);
    expect(find.text(emptyText), findsOneWidget);
    expect(find.text('I returned them'), findsNothing);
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
    expect(tampinha(TampinhaMood.sad), findsOneWidget);
    expect(find.text('Back to wallet'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('swipe left or long press removes one container, after asking', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '5601163108715'); // Luso Fruta, €0.10
    await backToWallet(tester);
    await scanByTyping(tester, '5601163101129'); // Luso pack of 6, €0.60
    await backToWallet(tester);
    expect(find.text('€0.70'), findsOneWidget);
    final fruta = find.textContaining('Melancia');
    final pack = find.textContaining('Pack 6');
    // At 320×640 the list is below the fold: scroll to a row first.
    Future<void> show(Finder row) async {
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
    }

    // Swipe, then Keep: nothing changes.
    await show(fruta);
    await tester.drag(fruta, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Remove this container?'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(fruta, findsOneWidget);
    expect(find.text('€0.70'), findsOneWidget);

    // Long press, then Remove: only the pack goes.
    await show(pack);
    await tester.longPress(pack);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(pack, findsNothing);
    expect(fruta, findsOneWidget);
    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);

    // Swipe, then Remove: the wallet is empty again.
    await show(fruta);
    await tester.drag(fruta, const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('€0.00'), findsOneWidget);
    expect(find.text(emptyText), findsOneWidget);
  });

  testWidgets('Back to wallet keeps the scan and goes home', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await scanByTyping(tester, '5601163108715');

    await tester.tap(find.text('Back to wallet'));
    await tester.pumpAndSettle();

    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('+€0.10'), findsOneWidget);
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
    expect(find.byType(Tampinha), findsNothing); // no pose for this one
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

  testWidgets('Settings switches language and theme at once', (tester) async {
    usePhoneSize(tester);
    final settings = Settings();
    await pumpApp(tester, settings: settings);
    expect(settings.locale, isNull);
    expect(settings.themeMode, ThemeMode.system);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Phone language'), findsOneWidget);
    await tester.tap(find.text('Português'));
    await tester.pumpAndSettle();
    expect(settings.locale, const Locale('pt'));
    expect(find.text('Definições'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('A minha carteira Volta'), findsOneWidget);
    expect(find.text(ptEuros('0,00')), findsOneWidget);
    expect(find.text('0 embalagens · ${ptEuros('0,10')} cada'), findsOneWidget);

    await tester.tap(find.byTooltip('Definições'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Definições'))).brightness,
      Brightness.dark,
    );

    // Back to the phone's language: the test runs in English.
    await tester.tap(find.text('Idioma do telemóvel'));
    await tester.pumpAndSettle();
    expect(settings.locale, isNull);
    expect(find.text('Settings'), findsOneWidget);
    // Tapping the chosen option again changes nothing.
    await tester.tap(find.text('Phone language'));
    await tester.pumpAndSettle();
    expect(settings.locale, isNull);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('signed out, Settings offers the optional sign-in', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await openAccountSection(tester);

    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(
      find.text(
        'Optional. Sign in to back up your wallet, history and settings and '
        'get them back on another phone.',
      ),
      findsOneWidget,
    );
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
  });

  testWidgets('sign-in not set up says so and stays signed out', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester); // account: null, as without Firebase
    await openAccountSection(tester);

    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(
      find.text("Sign-in isn't set up in this version of the app."),
      findsOneWidget,
    );
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
  });

  testWidgets('sign-in while offline fails, nothing written', (tester) async {
    usePhoneSize(tester);
    final account = MemoryAccount(readFails: true);
    await pumpApp(tester, account: account);
    await openAccountSection(tester);

    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "Couldn't sign in. Check your internet connection and try again.",
      ),
      findsOneWidget,
    );
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(account.writes, 0);
  });

  testWidgets('first sign-in backs up the phone, sign out keeps the data', (
    tester,
  ) async {
    usePhoneSize(tester);
    final wallet = Wallet()..add(scanOf(luso));
    final account = MemoryAccount();
    await pumpApp(tester, wallet: wallet, account: account);
    await openAccountSection(tester);

    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(find.text('person@example.com'), findsOneWidget);
    expect(
      find.text(
        'Your wallet, history and settings are backed up to this account.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);
    expect(account.backup!['wallet'], wallet.toJsonString());

    await tapVisible(tester, find.text('Sign out'));
    expect(
      find.text('Signed out. Your data stays on this phone.'),
      findsOneWidget,
    );
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('person@example.com'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('€0.10'), findsOneWidget);
  });

  testWidgets("different wallets: the account's replaces the phone's", (
    tester,
  ) async {
    usePhoneSize(tester);
    final wallet = Wallet()..add(scanOf(luso));
    await pumpApp(tester, wallet: wallet, account: accountWithOtherWallet());
    await openAccountSection(tester);

    await signInUntilAsked(tester, 'Sign in with Google');
    expect(find.text('Which wallet do you want to keep?'), findsOneWidget);
    expect(
      find.text('Account: €0.60 at home · €0.30 returned'),
      findsOneWidget,
    );
    expect(
      find.text('This phone: €0.10 at home · €0.00 returned'),
      findsOneWidget,
    );
    await tester.tap(find.text("Use my account's wallet"));
    await tester.pumpAndSettle();
    expect(find.text('person@example.com'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('€0.60'), findsOneWidget);
    expect(find.text('€0.30 returned all time'), findsOneWidget);
  });

  testWidgets("different wallets: the phone's replaces the account's", (
    tester,
  ) async {
    usePhoneSize(tester);
    final wallet = Wallet()..add(scanOf(luso));
    final account = accountWithOtherWallet();
    await pumpApp(tester, wallet: wallet, account: account);
    await openAccountSection(tester);

    await signInUntilAsked(tester, 'Sign in with Google');
    await tester.tap(find.text("Keep this phone's wallet"));
    await tester.pumpAndSettle();
    expect(find.text('person@example.com'), findsOneWidget);
    expect(account.backup!['wallet'], wallet.toJsonString());

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);
  });

  testWidgets('dismissing the wallet question cancels the sign-in', (
    tester,
  ) async {
    usePhoneSize(tester);
    final wallet = Wallet()..add(scanOf(luso));
    final account = accountWithOtherWallet();
    final backup = account.backup!['wallet'];
    await pumpApp(tester, wallet: wallet, account: account);
    await openAccountSection(tester);

    await signInUntilAsked(tester, 'Sign in with Google');
    await tester.tapAt(const Offset(5, 5)); // the barrier, outside the dialog
    await tester.pumpAndSettle();
    expect(find.text('Which wallet do you want to keep?'), findsNothing);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(account.writes, 0);
    expect(account.backup!['wallet'], backup);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('€0.10'), findsOneWidget);
    expect(find.text('€0.00 returned all time'), findsOneWidget);
  });

  testWidgets('Portuguese: the account section and question fit at 320×640', (
    tester,
  ) async {
    usePhoneSize(tester);
    final account = accountWithOtherWallet();
    await pumpApp(
      tester,
      wallet: Wallet()..add(scanOf(luso)),
      settings: Settings()..setLocale(const Locale('pt')),
      account: account,
    );
    await openAccountSection(tester, pt: true);
    expect(find.text('CONTA'), findsOneWidget);
    expect(find.textContaining('Opcional. Inicia sessão'), findsOneWidget);

    await signInUntilAsked(tester, 'Iniciar sessão com o Google');
    expect(find.text('Que carteira queres manter?'), findsOneWidget);
    expect(
      find.text(
        'Conta: ${ptEuros('0,60')} em casa · ${ptEuros('0,30')} devolvidos',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Este telemóvel: ${ptEuros('0,10')} em casa · '
        '${ptEuros('0,00')} devolvidos',
      ),
      findsOneWidget,
    );
    expect(find.text('Usar a da minha conta'), findsOneWidget);
    await tester.tap(find.text('Manter a deste telemóvel'));
    await tester.pumpAndSettle();

    expect(find.text('person@example.com'), findsOneWidget);
    expect(
      find.text(
        'A tua carteira, o histórico e as definições ficam guardados nesta '
        'conta.',
      ),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Terminar sessão'));
    expect(
      find.text('Sessão terminada. Os teus dados ficam neste telemóvel.'),
      findsOneWidget,
    );
  });

  testWidgets('Portuguese: every screen fits at 320×640', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester, settings: Settings()..setLocale(const Locale('pt')));
    expect(find.text(ptEuros('0,00')), findsOneWidget);
    expect(find.text('0 embalagens · ${ptEuros('0,10')} cada'), findsOneWidget);
    expect(find.text('${ptEuros('0,00')} devolvidos no total'), findsOneWidget);
    expect(find.text('Já as devolvi'), findsNothing);

    await scanByTyping(tester, '5601163108715', pt: true);
    expect(find.text('Embalagem Volta'), findsOneWidget);
    expect(find.text('+${ptEuros('0,10')}'), findsOneWidget);
    expect(
      find.text('adicionados à tua carteira · agora ${ptEuros('0,10')}'),
      findsOneWidget,
    );
    expect(find.text('Plástico'), findsOneWidget);
    expect(find.text('1 L'), findsOneWidget);
    expect(find.text('Anular'), findsOneWidget);
    await backToWallet(tester, pt: true);

    expect(find.text('1 embalagem · ${ptEuros('0,10')} cada'), findsOneWidget);
    expect(find.textContaining('Hoje, '), findsOneWidget);
    expect(find.textContaining('· plástico'), findsOneWidget);

    await tapVisible(tester, find.text('Já as devolvi'));
    expect(find.text('Devolveste as embalagens?'), findsOneWidget);
    expect(
      find.textContaining('recomeça em ${ptEuros('0,00')}'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ainda não'));
    await tester.pumpAndSettle();

    final row = find.textContaining('Melancia');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.longPress(row);
    await tester.pumpAndSettle();
    expect(find.text('Remover esta embalagem?'), findsOneWidget);
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    expect(row, findsOneWidget);

    await tapVisible(tester, find.text('Histórico e estatísticas'));
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('MAIS CONSUMIDOS'), findsOneWidget);
    expect(find.text('×1'), findsOneWidget); // on the podium
    expect(
      find.text('1 embalagem lida · ${ptEuros('0,10')} em depósitos'),
      findsOneWidget,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await scanByTyping(tester, '5601163002716', pt: true); // 7 L
    expect(find.text('Não é uma embalagem Volta'), findsOneWidget);
    expect(find.text('7 L'), findsOneWidget);
    expect(
      find.textContaining(
        'A Volta só abrange garrafas de plástico e latas de metal até 3 L.',
      ),
      findsOneWidget,
    );
    await backToWallet(tester, pt: true);

    await scanByTyping(tester, newCode, pt: true);
    expect(find.text('Produto não encontrado'), findsOneWidget);
    await tester.tap(find.text('Adicionar produto'));
    await tester.pumpAndSettle();
    expect(find.text('Escreve o nome'), findsOneWidget);
    expect(find.text('Indica os litros, p. ex. 0,33'), findsOneWidget);
    expect(find.text('Escolhe uma opção'), findsNWidgets(3));
    for (final choice in ['Lata', 'Pacote', 'Garrafa', 'Vidro', 'Sim']) {
      expect(find.text(choice), findsOneWidget);
    }
    await backToWallet(tester, pt: true);

    await scanByTyping(tester, '1234567890123', pt: true);
    expect(find.text('Produto desconhecido'), findsOneWidget);
    expect(
      find.textContaining('Esse número não é um código de barras válido.'),
      findsOneWidget,
    );
  });

  testWidgets('Portuguese pre-fill uses a decimal comma', (tester) async {
    usePhoneSize(tester);
    await pumpApp(
      tester,
      settings: Settings()..setLocale(const Locale('pt')),
      suggestion: const ProductSuggestion(liters: 0.33),
    );
    await scanByTyping(tester, newCode, pt: true);
    expect(find.text('0,33'), findsOneWidget);
    expect(
      find.text(
        'Preenchido com dados do Open Food Facts. Confirma antes de adicionar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('dark mode: every screen is dark and readable', (tester) async {
    // No scanner here: the contrast check runs real async code, and the
    // camera plugin, missing in tests, then throws.
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    const dark = ThemeMode.dark;
    final scan = Scan(
      product: luso,
      scannedAt: DateTime.now(),
      depositCents: 10,
    );
    final wallet = Wallet();
    await pumpApp(
      tester,
      wallet: wallet,
      settings: Settings()..setThemeMode(dark),
    );
    await expectDarkAndReadable(tester);

    wallet.add(scan);
    await tester.pumpAndSettle();
    expect(find.text('+€0.10'), findsOneWidget);
    await expectDarkAndReadable(tester);

    await tapVisible(tester, find.text('I returned them'));
    await expectDarkAndReadable(tester);
    await tester.tap(find.text('Not yet'));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('History and statistics'));
    expect(find.text('MOST CONSUMED'), findsOneWidget);
    await expectDarkAndReadable(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.byTooltip('Settings'));
    expect(find.text('THEME'), findsOneWidget);
    await expectDarkAndReadable(tester);
    await tester.ensureVisible(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(find.text('ACCOUNT'), findsOneWidget);
    await expectDarkAndReadable(tester);

    await pumpResult(tester, VoltaResult(scan), themeMode: dark);
    expect(find.text('Volta container'), findsOneWidget);
    await expectDarkAndReadable(tester);

    await pumpResult(
      tester,
      const NotVoltaResult(
        Product(
          ean: '5601163002716',
          name: 'Água Natural sem Gás Luso 7 L',
          material: ContainerMaterial.plastic,
          volumeLiters: 7,
          depositCents: 0,
        ),
      ),
      themeMode: dark,
    );
    expect(find.text('Not a Volta container'), findsOneWidget);
    await expectDarkAndReadable(tester);

    await pumpResult(
      tester,
      const UnknownProductResult('1234567890123'),
      themeMode: dark,
    );
    expect(find.text('Unknown product'), findsOneWidget);
    await expectDarkAndReadable(tester);

    final formWallet = Wallet();
    await pumpScreen(
      tester,
      ProductFormScreen(
        ean: newCode,
        wallet: formWallet,
        settings: Settings(),
        scanService: ScanService(
          catalog: Catalog(),
          contributions: MemoryContributions(),
          wallet: formWallet,
        ),
      ),
      themeMode: dark,
    );
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the name'), findsOneWidget);
    await expectDarkAndReadable(tester);
    semantics.dispose();
  });

  testWidgets('dark mode: the wallet question and signed-in row are readable', (
    tester,
  ) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    await pumpApp(
      tester,
      wallet: Wallet()..add(scanOf(luso)),
      settings: Settings()..setThemeMode(ThemeMode.dark),
      account: accountWithOtherWallet(),
    );
    await openAccountSection(tester);

    await signInUntilAsked(tester, 'Sign in with Google');
    expect(find.text('Which wallet do you want to keep?'), findsOneWidget);
    await expectDarkAndReadable(tester);

    await tester.tap(find.text("Keep this phone's wallet"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('person@example.com'), findsOneWidget);
    expect(
      find.text(
        'Your wallet, history and settings are backed up to this account.',
      ),
      findsOneWidget,
    );
    await expectDarkAndReadable(tester);
    semantics.dispose();
  });

  testWidgets('first launch: the wallet tour points at four things, once', (
    tester,
  ) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    final settings = await firstLaunch();
    expect(settings.tourSeen(Tour.wallet), isFalse);
    await pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();
    expect(find.text('My Volta wallet'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();

    await walkTour(
      tester,
      ['Money waiting at home', 'Last scanned', 'Scan a container', 'Settings'],
      bodies: [
        'Each Volta bottle or can you scan adds its €0.10 deposit here. You '
            'get it back when a Volta machine takes the container.',
        "The containers you scanned and haven't returned yet are listed here.",
        'Opens the camera to read the barcode of a bottle or can and tell you '
            "if it's Volta.",
        'Language, light or dark theme, an optional Google backup, and this '
            'guide again.',
      ],
    );
    expect(settings.tourSeen(Tour.wallet), isTrue);
    expect(settings.tourSeen(Tour.walletScans), isFalse); // nothing at home
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('walletTourSeen'), isTrue);

    // Next launch, from what this one saved.
    await tester.pumpWidget(const SizedBox());
    final next = Settings();
    await next.load();
    await pumpApp(tester, settings: next);
    await tester.pumpAndSettle();
    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Money waiting at home'), findsNothing);
  });

  testWidgets('with containers at home the two wallet tours run back to back', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(
      tester,
      settings: await firstLaunch(),
      wallet: Wallet()..add(scanOf(luso)),
    );
    await tester.pumpAndSettle();
    await walkTour(tester, [
      'Money waiting at home',
      'Last scanned',
      'Scan a container',
      'Settings',
    ]);
    await walkTour(tester, [
      'Damaged or lost?',
      'I returned them',
      'History and statistics',
    ]);
  });

  testWidgets('Skip and Back end a tour for good and leave the screen usable', (
    tester,
  ) async {
    usePhoneSize(tester);
    final settings = await firstLaunch();
    await pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
    expect(settings.tourSeen(Tour.wallet), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('walletTourSeen'), isTrue);

    await tester.tap(find.text('Scan a container'));
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Line up the barcode')), findsOneWidget);
    await tester.binding.handlePopRoute(); // Android Back
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
    expect(find.text('Scan a bottle or can'), findsOneWidget);
    expect(settings.tourSeen(Tour.scanner), isTrue);
    expect(prefs.getBool('scannerTourSeen'), isTrue);

    // Without a tour, Back leaves as before.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('each screen explains itself the first time only', (
    tester,
  ) async {
    usePhoneSize(tester);
    final settings = await firstLaunch({'walletTourSeen': true});
    await pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing); // nothing at home yet

    await tester.tap(find.text('Scan a container'));
    await tester.pumpAndSettle();
    await walkTour(
      tester,
      ['Line up the barcode', 'Type the code instead', 'Flash'],
      bodies: [
        "Hold the bars inside the frame. They're read on their own, with no "
            'button to press.',
        "Won't read? Type the number printed under the bars.",
        'Too dark to read the barcode? Turn the flash on here.',
      ],
    );

    await typeCode(tester, '5601163108715');
    expect(find.text('Volta container'), findsOneWidget);
    await walkTour(
      tester,
      ['Added to your wallet', 'Undo', 'Back to wallet'],
      bodies: [
        "It's a Volta container, so its deposit is already in your wallet.",
        'Scanned it by mistake? Undo takes it back out of your wallet.',
        'Keeps it in your wallet and takes you back there.',
      ],
    );

    // One container at home: the wallet now explains what to do with it.
    await tester.tap(find.text('Back to wallet'));
    await tester.pumpAndSettle();
    await walkTour(
      tester,
      ['Damaged or lost?', 'I returned them', 'History and statistics'],
      bodies: [
        'Swipe a container left, or long-press it, to take it off your '
            'wallet.',
        'Tap this once a Volta machine has taken your containers. The '
            'balance moves to your all-time returned total.',
        "Every container you've scanned, returned or not, and the drinks you "
            'have most.',
      ],
    );

    await scanByTyping(tester, '5601163108715');
    expect(find.text('Volta container'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await backToWallet(tester);
    expect(find.text('Next'), findsNothing);

    await scanByTyping(tester, '5601163002716'); // Luso 7 L
    expect(find.text('Not a Volta container'), findsOneWidget);
    await walkTour(
      tester,
      ['Why not?'],
      bodies: [
        "This says why it doesn't count. Nothing was added to your wallet.",
      ],
    );
    await backToWallet(tester);
    await scanByTyping(tester, '5601163002716');
    expect(find.text('Not a Volta container'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    await backToWallet(tester);

    await scanByTyping(tester, newCode);
    expect(find.text('Product not found'), findsOneWidget);
    await walkTour(
      tester,
      ['Does it show the Volta symbol?', 'Add product'],
      bodies: [
        "Look for it on the label. Without the symbol, it isn't Volta.",
        "Shares it with everyone using the app, then tells you if it's Volta.",
      ],
    );
    for (final tour in Tour.values) {
      expect(settings.tourSeen(tour), isTrue, reason: tour.name);
    }
  });

  testWidgets('with an Open Food Facts suggestion the form tour starts at '
      'what it filled in', (tester) async {
    usePhoneSize(tester);
    await pumpApp(
      tester,
      settings: await firstLaunch({
        'walletTourSeen': true,
        'scannerTourSeen': true,
      }),
      suggestion: const ProductSuggestion(name: 'Pepsi'),
    );
    await scanByTyping(tester, newCode);
    await walkTour(
      tester,
      ['Filled in for you', 'Does it show the Volta symbol?', 'Add product'],
      bodies: [
        'Open Food Facts filled in what it knows about this product. Check '
            'each answer.',
      ],
    );
  });

  testWidgets('How the app works closes Settings and shows every tour again', (
    tester,
  ) async {
    usePhoneSize(tester);
    final keys = [for (final tour in Tour.values) '${tour.name}TourSeen'];
    // Every tour seen but the wallet's (Tour.values.first), shown now in light.
    final settings = await firstLaunch({
      for (final key in keys.skip(1)) key: true,
    });
    await pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    // Called directly, twice: a double tap must not close the wallet too or
    // stack two tours.
    final onTap = tester
        .widget<ListTile>(find.widgetWithText(ListTile, 'How the app works'))
        .onTap!;
    onTap();
    onTap();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Settings'), findsNothing);
    expect(find.text('My Volta wallet'), findsOneWidget);
    expect(inTourCard(find.text('Money waiting at home')), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    // The card follows the theme picked since it last showed.
    final card = tester.widget<Material>(
      find
          .ancestor(
            of: inTourCard(find.text('Money waiting at home')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(card.color, buildTheme(Brightness.dark).colorScheme.inverseSurface);
    final prefs = await SharedPreferences.getInstance();
    for (final (i, tour) in Tour.values.indexed) {
      expect(settings.tourSeen(tour), isFalse, reason: tour.name);
      expect(prefs.get(keys[i]), isNull, reason: keys[i]);
    }

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan a container'));
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Line up the barcode')), findsOneWidget);
  });

  testWidgets('the camera is ignored while the scanner tour shows', (
    tester,
  ) async {
    usePhoneSize(tester);
    final wallet = Wallet();
    await pumpApp(
      tester,
      wallet: wallet,
      settings: await firstLaunch({'walletTourSeen': true}),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan a container'));
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Line up the barcode')), findsOneWidget);

    tester.widget<MobileScanner>(find.byType(MobileScanner)).onDetect!(
      const BarcodeCapture(barcodes: [Barcode(rawValue: '5601163108715')]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Volta container'), findsNothing);
    expect(inTourCard(find.text('Line up the barcode')), findsOneWidget);
    expect(wallet.balanceCents, 0);
  });

  testWidgets('a scan read before the scanner tour starts puts the tour off '
      'until the scanner is back on top, then the camera reads again', (
    tester,
  ) async {
    usePhoneSize(tester);
    final lookup = Completer<ProductSuggestion?>();
    final wallet = Wallet();
    await pumpApp(
      tester,
      wallet: wallet,
      settings: await firstLaunch({
        'walletTourSeen': true,
        'formTourSeen': true,
      }),
      suggest: (_) => lookup.future, // a slow Open Food Facts
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan a container'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50)); // still sliding in
    void detect(String code) => tester
        .widget<MobileScanner>(find.byType(MobileScanner))
        .onDetect!(BarcodeCapture(barcodes: [Barcode(rawValue: code)]));
    detect(newCode);
    // Not pumpAndSettle: the lookup spinner never settles.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Next'), findsNothing);

    lookup.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Product not found'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await tester.binding.handlePopRoute(); // back to the scanner
    await tester.pumpAndSettle();
    await walkTour(tester, [
      'Line up the barcode',
      'Type the code instead',
      'Flash',
    ]);

    detect('5601163108715');
    await tester.pumpAndSettle();
    expect(find.text('Volta container'), findsOneWidget);
    expect(wallet.balanceCents, 10);
  });

  testWidgets('after Skip the second wallet tour waits for the next scan; a '
      'tour whose targets go away ends unseen', (tester) async {
    usePhoneSize(tester);
    final wallet = Wallet()..add(scanOf(luso));
    final settings = await firstLaunch();
    await pumpApp(tester, settings: settings, wallet: wallet);
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Money waiting at home')), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);

    wallet.add(scanOf(luso));
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Damaged or lost?')), findsOneWidget);

    // As a restored backup with nothing at home would.
    wallet.reset();
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
    expect(settings.tourSeen(Tour.walletScans), isFalse);

    wallet.add(scanOf(luso));
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Damaged or lost?')), findsOneWidget);
  });

  testWidgets('closing the app mid-tour leaves nothing behind and shows the '
      'tour again next time', (tester) async {
    usePhoneSize(tester);
    final settings = await firstLaunch();
    await pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();
    // A second tap on the card already moving on must not skip a step.
    final next = tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Next'))
        .onPressed!;
    next();
    await tester.pump();
    next();
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Last scanned')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(find.text('Last scanned'), findsNothing);
    expect(find.text('Next'), findsNothing);
    expect(settings.tourSeen(Tour.wallet), isFalse);

    await pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Money waiting at home')), findsOneWidget);
  });

  testWidgets('Portuguese: the tours fit at 320×640 with double text', (
    tester,
  ) async {
    usePhoneSize(tester);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await pumpApp(
      tester,
      settings: await firstLaunch({'languageCode': 'pt'}),
      suggestion: const ProductSuggestion(name: 'Pepsi'),
    );
    await tester.pumpAndSettle();
    await walkTour(tester, [
      'Dinheiro à tua espera em casa',
      'Últimas leituras',
      'Ler uma embalagem',
      'Definições',
    ], pt: true);

    await tester.tap(find.text('Ler uma embalagem'));
    await tester.pumpAndSettle();
    await walkTour(tester, [
      'Alinha o código de barras',
      'Escrever o código',
      'Lanterna',
    ], pt: true);

    await typeCode(tester, newCode, pt: true);
    await walkTour(tester, [
      'Já preenchido',
      'Tem o símbolo Volta?',
      'Adicionar produto',
    ], pt: true);
  });

  // Also the result's tags and the wallet's scan rows, which once overflowed
  // at double text (the test font is wider than real ones).
  testWidgets('Portuguese: the result and scan tours fit at 320×640 with '
      'double text', (tester) async {
    usePhoneSize(tester);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await pumpApp(
      tester,
      settings: await firstLaunch({
        'languageCode': 'pt',
        'walletTourSeen': true,
        'scannerTourSeen': true,
      }),
    );
    await scanByTyping(tester, '5601163108715', pt: true);
    await walkTour(tester, [
      'Adicionada à tua carteira',
      'Anular',
      'Voltar à carteira',
    ], pt: true);
    await tapVisible(tester, find.text('Voltar à carteira'));
    await walkTour(tester, [
      'Estragou-se ou perdeu-se?',
      'Já as devolvi',
      'Histórico e estatísticas',
    ], pt: true);

    await scanByTyping(tester, '5601163002716', pt: true);
    await walkTour(tester, ['Porque não?'], pt: true);
  });

  testWidgets('dark mode and screen readers: the tour card is readable and '
      'the only thing reachable', (tester) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, settings: await firstLaunch({'themeMode': 'dark'}));
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Money waiting at home')), findsOneWidget);
    await expectDarkAndReadable(tester);
    expect(
      tester.getSemantics(find.text('Money waiting at home')),
      isSemantics(isHeader: true),
    );
    for (final button in ['Next', 'Skip']) {
      expect(
        tester.getSemantics(find.text(button)),
        isSemantics(label: button, isButton: true, hasTapAction: true),
      );
    }
    // The dimmed wallet behind can't be reached.
    expect(find.semantics.byLabel('Scan a container'), findsNothing);
    expect(find.semantics.byLabel('Next'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await pumpScreen(
      tester,
      ResultScreen(
        result: const NotVoltaResult(
          Product(
            ean: '5601163002716',
            name: 'Água Natural sem Gás Luso 7 L',
            material: ContainerMaterial.plastic,
            volumeLiters: 7,
            depositCents: 0,
          ),
        ),
        wallet: Wallet(),
        settings: await firstLaunch(),
      ),
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();
    expect(inTourCard(find.text('Why not?')), findsOneWidget);
    await expectDarkAndReadable(tester);
    semantics.dispose();
  });
}
