import 'package:flutter/material.dart';

import 'package:revolta/data/scan_service.dart';
import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/screens/history_screen.dart';
import 'package:revolta/screens/scanner_screen.dart';
import 'package:revolta/screens/settings_screen.dart';
import 'package:revolta/state/account_sync.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/tampinha.dart';
import 'package:revolta/theme.dart';
import 'package:revolta/utils/format.dart';

/// S1: balance, last scanned containers and the scan button.
class WalletScreen extends StatelessWidget {
  const WalletScreen({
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

  void _openScanner(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScannerScreen(scanService: scanService, wallet: wallet),
      ),
    );
  }

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HistoryScreen(wallet: wallet)),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(settings: settings, sync: sync),
      ),
    );
  }

  /// Takes one container off the wallet (damaged, lost: it won't be
  /// accepted). True if the person confirmed and it was removed.
  Future<bool> _confirmRemove(BuildContext context, Scan scan) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.removeTitle),
        content: Text(
          l.removeBody(scan.product.name, formatEuros(scan.depositCents, l)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.removeKeep),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.removeConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    wallet.remove(scan);
    return true;
  }

  /// After a return at a Volta machine: the balance moves to the returned
  /// total and the wallet starts again (Wallet.reset).
  Future<void> _confirmReturned(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.returnedTitle),
        content: Text(
          l.returnedBody(
            formatEuros(wallet.balanceCents, l),
            formatEuros(0, l),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.returnedNotYet),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.returnedYes),
          ),
        ],
      ),
    );
    if (confirmed ?? false) wallet.reset();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: ListenableBuilder(
            listenable: wallet,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Scrolls as one page so small screens and big fonts fit.
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(onSettings: () => _openSettings(context)),
                        const SizedBox(height: 20),
                        _BalanceCard(
                          balanceCents: wallet.balanceCents,
                          containerCount: wallet.containerCount,
                          returnedCents: wallet.returnedCents,
                          onReturned: wallet.scans.isEmpty
                              ? null
                              : () => _confirmReturned(context),
                        ),
                        const SizedBox(height: 16),
                        _RecentScans(
                          scans: wallet.scans,
                          onRemove: (scan) => _confirmRemove(context, scan),
                        ),
                        if (wallet.history.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => _openHistory(context),
                            icon: const Icon(Icons.bar_chart),
                            label: Text(l.walletHistoryButton),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => _openScanner(context),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(l.walletScanButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Retorna',
                style: textTheme.bodyLarge?.copyWith(
                  color: ColorScheme.of(context).onSurfaceVariant,
                ),
              ),
              Text(
                l.walletTitle,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined),
          tooltip: l.settingsTitle,
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balanceCents,
    required this.containerCount,
    required this.returnedCents,
    required this.onReturned,
  });

  final int balanceCents;
  final int containerCount;
  final int returnedCents;

  /// Null when there is nothing at home to return.
  final VoidCallback? onReturned;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      decoration: BoxDecoration(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.walletBalanceLabel,
            style: textTheme.bodyLarge?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            formatEuros(balanceCents, l),
            style: textTheme.displayLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.walletContainersEach(
              containerCount,
              formatEuros(voltaDepositCents, l),
            ),
            style: textTheme.bodyLarge?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            l.walletReturnedAllTime(formatEuros(returnedCents, l)),
            style: textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
          if (onReturned case final onReturned?) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onReturned,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70, width: 1.5),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.recycling),
              label: Text(l.walletReturnedButton),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentScans extends StatelessWidget {
  const _RecentScans({required this.scans, required this.onRemove});

  final List<Scan> scans;

  /// Asks before removing [Scan] from the wallet; true if it was removed.
  final Future<bool> Function(Scan) onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final scheme = ColorScheme.of(context);
    return Card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
            child: Text(
              l.walletLastScanned,
              style: textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                letterSpacing: 1.2,
              ),
            ),
          ),
          if (scans.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
              child: Column(
                spacing: 8,
                children: [
                  const Tampinha(TampinhaMood.hello, height: 110),
                  Text(
                    l.walletEmpty,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
              itemCount: scans.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final scan = scans[i];
                // Swipe left, or long press, to remove a container that won't
                // be accepted any more (damaged, lost).
                return Dismissible(
                  key: ObjectKey(scan),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => onRemove(scan),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    color: scheme.errorContainer,
                    child: Icon(
                      Icons.delete_outline,
                      color: scheme.onErrorContainer,
                    ),
                  ),
                  child: InkWell(
                    onLongPress: () => onRemove(scan),
                    child: _ScanTile(scan: scan),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan});

  final Scan scan;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final scheme = ColorScheme.of(context);
    final product = scan.product;
    final strong = textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              materialLabel(product.material, l)[0],
              style: strong?.copyWith(color: scheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${formatScanTime(scan.scannedAt, l)} · '
                  '${materialShortLabel(product.material, l)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '+${formatEuros(scan.depositCents, l)}',
            style: strong?.copyWith(color: scheme.primary),
          ),
        ],
      ),
    );
  }
}
