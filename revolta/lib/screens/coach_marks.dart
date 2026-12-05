import 'package:flutter/material.dart';
import 'package:showcaseview/showcaseview.dart';

import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/state/settings.dart';

// One scope per State, not per screen type: two of the same screen can be
// alive during a route transition, and unregister removes a scope by name.
var _scopes = 0;

/// One-time coach-mark tours that dim a screen and point at its real controls,
/// one at a time. Each tour is marked seen once finished, skipped or left with
/// Back.
mixin CoachMarks<T extends StatefulWidget> on State<T> {
  Settings get settings;

  /// The tour due now, with its targets in order, or null. Read when
  /// scheduling and again when starting.
  ({Tour tour, List<GlobalKey> keys})? nextTour();

  late final ShowcaseView _view = ShowcaseView.register(
    scope: 'tour${_scopes++}',
    enableAutoScroll: true,
    semanticEnable: true,
    // The bounce repeats forever, so pumpAndSettle would never return.
    disableMovingAnimation: true,
    onFinish: () => _ended(finished: true),
    onDismiss: (_) => _ended(finished: false),
  );

  Tour? _running;
  List<GlobalKey> _keys = const [];
  bool _waiting = false;

  bool get touring => _running != null;

  @override
  void initState() {
    super.initState();
    _view; // registered before the first Showcase builds
    checkTours();
  }

  @override
  void dispose() {
    // unregister only closes the overlay while this scope is the package's
    // current one; a screen built in the same frame would leave it stuck.
    // Not marked seen: it shows again next time.
    if (touring) {
      _running = null;
      _view.dismiss();
    }
    _view.unregister();
    super.dispose();
  }

  /// Starts the due tour once this screen is on top and still. While one
  /// runs, ends it unseen if one of its targets went away (a restored backup
  /// emptied the wallet): the package would otherwise hang or skip steps.
  void checkTours() {
    if (touring) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !touring || _keys.every(_view.isTargetRendered)) return;
        setState(() => _running = null); // first: dismiss must not mark it
        _view.dismiss();
        checkTours();
      });
      return;
    }
    if (_waiting || nextTour() == null) return;
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback(_startWhenSettled);
  }

  void _startWhenSettled(Duration _) {
    if (!mounted) return;
    // Not under another route, dialog or sheet, nor during a transition.
    final route = ModalRoute.of(context);
    if (route != null &&
        (!route.isCurrent ||
            (route.animation?.isAnimating ?? false) ||
            (route.secondaryAnimation?.isAnimating ?? false))) {
      WidgetsBinding.instance.addPostFrameCallback(_startWhenSettled);
      return;
    }
    _waiting = false;
    final next = nextTour();
    // In showcaseview 5 the GlobalKey is only an id: currentContext is null.
    if (next == null || !next.keys.every(_view.isTargetRendered)) return;
    setState(() => _running = next.tour);
    _keys = next.keys;
    _view.startShowCase(next.keys);
  }

  /// Done ([finished]), or Skip or Back while it shows.
  void _ended({required bool finished}) {
    final tour = _running;
    if (tour == null) return;
    settings.markTourSeen(tour);
    if (!mounted) return;
    setState(() => _running = null);
    // After Done the wallet's second tour follows straight on; after Skip or
    // Back it waits for the next scan or launch.
    if (finished) checkTours();
  }

  /// [child], spotlighted with [title] and [text] when its tour gets to it.
  Widget coachMark({
    required GlobalKey key,
    required String title,
    required String text,
    bool last = false,
    BorderRadius? radius,
    required Widget child,
  }) {
    return Showcase.withWidget(
      key: key,
      // Explicit: otherwise a row rebuilt behind another screen would join
      // that screen's scope.
      scope: _view.scope,
      targetBorderRadius: radius,
      targetPadding: const EdgeInsets.all(4),
      container: _TourCard(
        view: _view,
        step: key,
        title: title,
        text: text,
        last: last,
      ),
      child: child,
    );
  }

  /// Back during a tour ends the tour and stays on the screen.
  Widget backSkipsTour(Widget child) {
    return PopScope(
      canPop: !touring,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _view.dismiss();
      },
      child: child,
    );
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.view,
    required this.step,
    required this.title,
    required this.text,
    required this.last,
  });

  final ShowcaseView view;
  final GlobalKey step;
  final String title;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: scheme.inversePrimary,
    );
    // completed(step), not next(): a second tap on a card already moving on
    // must not skip a step.
    void advance() => view.completed(step);

    // Screen readers reach only the card: the dimmed screen can't be used.
    return BlockSemantics(
      // The package lays this out with unbounded width first: no Expanded,
      // Spacer or full-width buttons in here.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 360,
          maxHeight: MediaQuery.sizeOf(context).height / 2,
        ),
        child: Material(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(16),
          // Scrolls when large text makes it taller than half the screen.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onInverseSurface,
                    ),
                  ),
                ),
                Text(
                  text,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onInverseSurface,
                  ),
                ),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    if (!last)
                      TextButton(
                        style: buttonStyle,
                        onPressed: view.dismiss,
                        child: Text(l.tourSkip),
                      ),
                    TextButton(
                      style: buttonStyle,
                      onPressed: advance,
                      child: Text(last ? l.tourDone : l.tourNext),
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
