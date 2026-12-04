import 'package:flutter/material.dart';

import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/utils/format.dart';

/// Every container ever scanned, returned or not, and the products scanned
/// most.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final muted = ColorScheme.of(context).onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(title: Text(l.historyTitle)),
      body: ListenableBuilder(
        listenable: wallet,
        builder: (context, _) {
          final history = wallet.history;
          if (history.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l.historyEmpty,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(color: muted),
                ),
              ),
            );
          }
          final atHome = wallet.scans.length;
          final cents = history.fold(0, (sum, s) => sum + s.depositCents);
          final top = wallet.mostConsumed.take(5).toList();
          // Built as it scrolls: the history only grows.
          return ListView.builder(
            // No SafeArea: keep the last row above Android's navigation bar.
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              20 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: history.length + 3,
            itemBuilder: (context, i) => switch (i) {
              0 => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  l.historySummary(
                    cents ~/ voltaDepositCents,
                    formatEuros(cents, l),
                  ),
                  style: textTheme.bodyLarge?.copyWith(color: muted),
                ),
              ),
              1 => _MostConsumed(top: top),
              2 => Padding(
                padding: const EdgeInsets.fromLTRB(0, 24, 0, 4),
                // Scans, not containers: a 6-pack is one row.
                child: Text(l.historyAllScans, style: _label(context)),
              ),
              _ => _HistoryTile(scan: history[i - 3], atHome: i - 3 < atHome),
            },
          );
        },
      ),
    );
  }
}

TextStyle? _label(BuildContext context) => TextTheme.of(context).labelLarge
    ?.copyWith(
      color: ColorScheme.of(context).onSurfaceVariant,
      letterSpacing: 1.2,
    );

TextStyle? _strong(BuildContext context) => TextTheme.of(context).titleMedium
    ?.copyWith(
      color: ColorScheme.of(context).primary,
      fontWeight: FontWeight.w700,
    );

class _MostConsumed extends StatelessWidget {
  const _MostConsumed({required this.top});

  final List<({Product product, int containers})> top;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final scheme = ColorScheme.of(context);
    final most = top.first.containers;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(l.historyMostConsumed, style: _label(context)),
            for (final (:product, :containers) in top)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        l.historyContainers(containers),
                        style: _strong(context),
                      ),
                    ],
                  ),
                  // The count is in the text; a screen reader would read the
                  // bar as a percentage of the top product, which means nothing.
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: most == 0 ? 0 : containers / most,
                      minHeight: 6,
                      color: scheme.primary,
                      backgroundColor: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.scan, required this.atHome});

  final Scan scan;
  final bool atHome;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final muted = textTheme.bodyMedium?.copyWith(
      color: ColorScheme.of(context).onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scan.product.name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${formatScanTime(scan.scannedAt, l)} · '
                  '${atHome ? l.historyAtHome : l.historyReturned}',
                  style: muted,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '+${formatEuros(scan.depositCents, l)}',
            // Returned money is already back in your pocket.
            style: atHome ? _strong(context) : muted,
          ),
        ],
      ),
    );
  }
}
