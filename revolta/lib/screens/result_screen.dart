import 'package:flutter/material.dart';

import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/screens/coach_marks.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/tampinha.dart';
import 'package:revolta/utils/format.dart';

/// S3 / S4: what the scanned barcode turned out to be.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.result,
    required this.wallet,
    required this.settings,
  });

  final ScanResult result;
  final Wallet wallet;
  final Settings settings;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with CoachMarks {
  final _bannerKey = GlobalKey();
  final _undoKey = GlobalKey();
  final _homeKey = GlobalKey();
  final _whyKey = GlobalKey();

  ScanResult get result => widget.result;

  @override
  Settings get settings => widget.settings;

  @override
  ({Tour tour, List<GlobalKey> keys})? nextTour() => switch (result) {
    VoltaResult() when !settings.tourSeen(Tour.volta) => (
      tour: Tour.volta,
      keys: [_bannerKey, _undoKey, _homeKey],
    ),
    NotVoltaResult() when !settings.tourSeen(Tour.notVolta) => (
      tour: Tour.notVolta,
      keys: [_whyKey],
    ),
    _ => null,
  };

  void _undo(BuildContext context) {
    widget.wallet.undoLast();
    _home(context);
  }

  /// Closes this result and the scanner underneath; the scan stays.
  void _home(BuildContext context) =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  List<Widget> _content(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = ColorScheme.of(context);
    return switch (result) {
      VoltaResult(:final scan) => [
        coachMark(
          key: _bannerKey,
          title: l.tourAddedTitle,
          text: l.tourAddedBody,
          radius: BorderRadius.circular(24),
          child: _StatusBanner(
            mood: TampinhaMood.happy,
            color: scheme.onPrimaryContainer,
            background: scheme.primaryContainer,
            title: l.resultVoltaTitle,
            amount: '+${formatEuros(scan.depositCents, l)}',
            caption: l.resultAdded(formatEuros(widget.wallet.balanceCents, l)),
          ),
        ),
        _ProductCard(
          name: scan.product.name,
          ean: scan.product.ean,
          tags: [
            _Tag(materialLabel(scan.product.material, l)),
            _Tag(formatLiters(scan.product.volumeLiters, l)),
            const _Tag('Volta', icon: Icons.check),
          ],
        ),
        _NoteCard(lead: l.resultTipLead, text: l.resultTip),
      ],
      NotVoltaResult(:final product) => [
        _StatusBanner(
          mood: TampinhaMood.sad,
          color: scheme.onErrorContainer,
          background: scheme.errorContainer,
          title: l.resultNotVoltaTitle,
          caption: l.resultNothingAdded,
        ),
        _ProductCard(
          name: product.name,
          ean: product.ean,
          tags: [
            _Tag(
              materialLabel(product.material, l),
              warning: !isVoltaMaterial(product.material),
            ),
            _Tag(
              formatLiters(product.volumeLiters, l),
              warning: !isVoltaSize(product.volumeLiters),
            ),
          ],
        ),
        coachMark(
          key: _whyKey,
          title: l.tourWhyTitle,
          text: l.tourWhyBody,
          last: true,
          radius: BorderRadius.circular(18),
          child: _NoteCard(
            lead: l.resultWhyLead,
            text: switch (notVoltaReason(product)) {
              NotVoltaReason.carton => l.reasonCarton,
              NotVoltaReason.noSymbol => l.reasonNoSymbol,
              NotVoltaReason.general => l.reasonGeneral,
            },
          ),
        ),
      ],
      UnknownProductResult(:final ean) => [
        _StatusBanner(
          icon: Icons.question_mark,
          color: scheme.onErrorContainer,
          background: scheme.errorContainer,
          title: l.productNotFound,
          caption: l.resultNothingAdded,
        ),
        _ProductCard(name: l.resultUnknownProduct, ean: ean),
        _NoteCard(lead: l.resultWhyLead, text: l.resultInvalidCode),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return backSkipsTour(
      Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: _content(context),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Back to the scanner, which is still open underneath.
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.scanNext),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (result is VoltaResult)
                      Expanded(
                        child: coachMark(
                          key: _undoKey,
                          title: l.resultUndo,
                          text: l.tourUndoBody,
                          child: TextButton(
                            onPressed: () => _undo(context),
                            child: Text(l.resultUndo),
                          ),
                        ),
                      ),
                    Expanded(
                      child: coachMark(
                        key: _homeKey,
                        title: l.resultBackToWallet,
                        text: l.tourBackBody,
                        last: true,
                        child: TextButton(
                          onPressed: () => _home(context),
                          child: Text(l.resultBackToWallet),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    this.icon,
    this.mood,
    required this.color,
    required this.background,
    required this.title,
    required this.caption,
    this.amount,
  });

  /// Shown in a circle when there's no Tampinha pose for this result.
  final IconData? icon;
  final TampinhaMood? mood;
  final Color color;
  final Color background;
  final String title;
  final String caption;
  final String? amount;

  @override
  Widget build(BuildContext context) {
    final textTheme = TextTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          if (mood case final mood?)
            // In dark mode the banner is dark green like Tampinha's arms and
            // cap; a light disc keeps the whole mascot visible.
            Theme.of(context).brightness == Brightness.dark
                ? DecoratedBox(
                    // primaryFixed is a light mint in both modes.
                    decoration: BoxDecoration(
                      color: ColorScheme.of(context).primaryFixed,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Tampinha(mood, height: 120),
                    ),
                  )
                : Tampinha(mood, height: 130)
          else
            CircleAvatar(
              radius: 42,
              backgroundColor: color,
              child: Icon(icon, color: background, size: 44),
            ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (amount case final amount?)
            Text(
              amount,
              style: textTheme.displayMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.name,
    required this.ean,
    this.tags = const [],
  });

  final String name;
  final String ean;
  final List<_Tag> tags;

  @override
  Widget build(BuildContext context) {
    final textTheme = TextTheme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'EAN $ean',
              style: textTheme.bodyLarge?.copyWith(
                color: ColorScheme.of(context).onSurfaceVariant,
              ),
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: tags),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small pill like "Plastic" or "1.5 L". Red when it's why Volta said no.
class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.icon, this.warning = false});

  final String label;
  final IconData? icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.of(context);
    final color = warning ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: warning ? scheme.errorContainer : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          // Flexible: with very large text a long label wraps inside the pill.
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
          if (icon != null) Icon(icon, color: color, size: 16),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.lead, required this.text});

  final String lead;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = TextTheme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$lead ',
                style: TextStyle(
                  color: ColorScheme.of(context).onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextSpan(text: text),
            ],
          ),
          style: textTheme.bodyLarge?.copyWith(
            color: ColorScheme.of(context).onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
