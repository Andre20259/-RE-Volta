import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:revolta/data/account.dart';
import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/scan_service.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/screens/wallet_screen.dart';
import 'package:revolta/state/account_sync.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final wallet = Wallet();
  await wallet.load();
  // Before runApp, so the first frame already has the saved language and theme.
  final settings = Settings();
  await settings.load();
  final scanService = ScanService(
    catalog: Catalog(),
    contributions: await openContributions(),
    wallet: wallet,
  );
  final sync = AccountSync(
    account: await openAccount(),
    wallet: wallet,
    settings: settings,
  );
  // Not awaited: the first frame shows the phone's data, the backup follows.
  unawaited(sync.start());
  runApp(
    RetornaApp(
      wallet: wallet,
      scanService: scanService,
      settings: settings,
      sync: sync,
    ),
  );
}

class RetornaApp extends StatelessWidget {
  const RetornaApp({
    super.key,
    required this.wallet,
    required this.scanService,
    required this.settings,
    required this.sync,
  });

  final Wallet wallet;
  final ScanService scanService;
  final Settings settings;
  final AccountSync sync;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Retorna',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: settings.themeMode,
        locale: settings.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Status-bar icons for screens without an AppBar, which sets its own.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: child!,
        ),
        home: WalletScreen(
          wallet: wallet,
          scanService: scanService,
          settings: settings,
          sync: sync,
        ),
      ),
    );
  }
}
