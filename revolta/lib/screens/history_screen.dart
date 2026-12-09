import 'package:flutter/material.dart';

import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/theme.dart';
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
          final top = wallet.mostConsumed.take(3).toList();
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
              1 => _Podium(top: top),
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

/// The three products scanned most, on a podium: gold in the middle, silver on
/// its left, bronze on its right.
class _Podium extends StatelessWidget {
  const _Podium({required this.top});

  /// Most first, at most three.
  final List<({Product product, int containers})> top;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(l.historyMostConsumed, style: _label(context)),
            Row(
              // Steps stand on one floor.
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: [
                for (final place in const [2, 1, 3])
                  Expanded(
                    // An empty place keeps gold in the middle.
                    child: place <= top.length
                        ? _Step(place: place, entry: top[place - 1])
                        : const SizedBox(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One place on the podium: the product and its count, on a step as tall as
/// its rank.
class _Step extends StatelessWidget {
  const _Step({required this.place, required this.entry});

  final int place;
  final ({Product product, int containers}) entry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final (medal, color, height) = switch (place) {
      1 => (l.historyGold, AppColors.gold, 84.0),
      2 => (l.historySilver, AppColors.silver, 60.0),
      _ => (l.historyBronze, AppColors.bronze, 44.0),
    };
    // Read as "Gold, <name>, 6 containers".
    return MergeSemantics(
      child: Semantics(
        label: medal,
        child: Column(
          spacing: 6,
          children: [
            Text(
              entry.product.name,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            // Short: "6 embalagens" broke mid-word in a third of a small phone.
            Text(
              '×${entry.containers}',
              semanticsLabel: l.historyContainers(entry.containers),
              textAlign: TextAlign.center,
              style: _strong(context),
            ),
            ExcludeSemantics(
              child: Container(
                // Grows with the text, so the number fits and the order shows.
                height: MediaQuery.textScalerOf(context).scale(height),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: Text(
                  '$place',
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.podiumText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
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
