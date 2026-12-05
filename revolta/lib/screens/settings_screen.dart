import 'package:flutter/material.dart';

import 'package:revolta/data/account.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/state/account_sync.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/utils/format.dart';

/// Language, theme and the optional account. Each tap applies at once and is
/// kept on the phone.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings, required this.sync});

  final Settings settings;
  final AccountSync sync;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = TextTheme.of(context).labelLarge?.copyWith(
      color: ColorScheme.of(context).onSurfaceVariant,
      letterSpacing: 1.2,
    );
    Widget section(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(text, style: label),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, sync]),
        builder: (context, _) => ListView(
          // No SafeArea: keep the last row above Android's navigation bar.
          padding: EdgeInsets.only(
            bottom: 20 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            // First, so it shows without scrolling and needs no section.
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(l.settingsHowItWorks),
              // The wallet starts its tour once Settings has closed.
              // popUntil, not pop: a second tap must not close the wallet.
              onTap: () {
                settings.resetTours();
                Navigator.popUntil(context, (route) => route.isFirst);
              },
            ),
            section(l.settingsLanguage),
            RadioGroup<Locale?>(
              groupValue: settings.locale,
              onChanged: settings.setLocale,
              child: Column(
                children: [
                  RadioListTile<Locale?>(
                    value: null,
                    title: Text(l.settingsLanguageSystem),
                  ),
                  // Each language named in itself, so it can be found from
                  // the other.
                  const RadioListTile<Locale?>(
                    value: Locale('en'),
                    title: Text('English'),
                  ),
                  const RadioListTile<Locale?>(
                    value: Locale('pt'),
                    title: Text('Português'),
                  ),
                ],
              ),
            ),
            section(l.settingsTheme),
            RadioGroup<ThemeMode>(
              groupValue: settings.themeMode,
              onChanged: (mode) => settings.setThemeMode(mode!),
              child: Column(
                children: [
                  RadioListTile(
                    value: ThemeMode.system,
                    title: Text(l.settingsThemeSystem),
                  ),
                  RadioListTile(
                    value: ThemeMode.light,
                    title: Text(l.settingsLight),
                  ),
                  RadioListTile(
                    value: ThemeMode.dark,
                    title: Text(l.settingsDark),
                  ),
                ],
              ),
            ),
            section(l.settingsAccount),
            _AccountSection(sync: sync),
          ],
        ),
      ),
    );
  }
}

/// Optional Google sign-in that backs up the wallet, history and settings.
class _AccountSection extends StatefulWidget {
  const _AccountSection({required this.sync});

  final AccountSync sync;

  @override
  State<_AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<_AccountSection> {
  bool _busy = false;

  void _show(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _signIn() async {
    setState(() => _busy = true);
    final result = await widget.sync.signIn(chooseAccount: _askWhichWallet);
    if (!mounted) return;
    setState(() => _busy = false);
    // After the await: the account's settings may have changed the language.
    final l = AppLocalizations.of(context);
    switch (result) {
      case SignInResult.unavailable:
        _show(l.accountUnavailable);
      case SignInResult.failed:
        _show(l.accountFailed);
      case SignInResult.signedIn || SignInResult.cancelled:
        break;
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    await widget.sync.signOut();
    if (!mounted) return;
    setState(() => _busy = false);
    _show(AppLocalizations.of(context).accountSignedOut);
  }

  /// True keeps the account's wallet, false this phone's; null (dismissed)
  /// cancels the sign-in.
  Future<bool?> _askWhichWallet(Wallet account, Wallet phone) async {
    // The person may have left Settings while the backup was being read.
    if (!mounted) return null;
    final l = AppLocalizations.of(context);
    String amounts(String Function(String, String) line, Wallet wallet) => line(
      formatEuros(wallet.balanceCents, l),
      formatEuros(wallet.returnedCents, l),
    );
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l.accountChooseTitle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(l.accountChooseBody),
            Text(amounts(l.accountChooseAccount, account)),
            Text(amounts(l.accountChoosePhone, phone)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.accountKeepPhone),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.accountUseAccount),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (widget.sync.email case final email?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: Text(email, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(l.accountSignedIn),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton(
              onPressed: _busy ? null : _signOut,
              child: Text(l.accountSignOut),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            l.accountExplain,
            style: TextTheme.of(context).bodyMedium
                ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _signIn,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.login),
            label: Text(l.accountSignIn),
          ),
        ],
      ),
    );
  }
}
