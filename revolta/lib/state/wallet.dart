import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/data/ean.dart';
import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';

/// The containers waiting at home, the deposit they add up to, the all-time
/// total already returned, and every container ever scanned. Kept on the
/// device once [load] has run.
class Wallet extends ChangeNotifier {
  // One key for everything, so Reset is saved in a single write: with two
  // keys, the app being killed between them lost the returned total.
  static const _key = 'wallet';

  // Every scan, newest first. The newest [_atHome] of them are still at home:
  // add puts one there, Undo takes it back out, Reset sends them all home.
  final _history = <Scan>[];
  int _atHome = 0;
  int _returnedCents = 0;
  SharedPreferences? _prefs;

  /// Containers waiting at home, newest first.
  List<Scan> get scans => List.unmodifiable(_history.take(_atHome));

  /// Every container scanned into the wallet, newest first, including the
  /// ones already returned: Reset keeps them, only Undo removes one. The
  /// first [scans].length of them are the ones still at home.
  List<Scan> get history => UnmodifiableListView(_history);

  /// Deposit waiting at home, in cents.
  int get balanceCents =>
      _history.take(_atHome).fold(0, (sum, s) => sum + s.depositCents);

  /// Containers waiting at home; a 60-cent 6-pack scan counts as 6.
  int get containerCount => balanceCents ~/ voltaDepositCents;

  /// Deposit returned so far, in cents. Only [reset] adds to it.
  int get returnedCents => _returnedCents;

  /// Products by how many of their containers were ever scanned, most first
  /// (a 6-pack counts 6); equal counts with the most recently scanned first.
  List<({Product product, int containers})> get mostConsumed {
    final byProduct = <String, ({Product product, int containers})>{};
    // Newest first, so each product shows the name it was last scanned with.
    for (final scan in _history) {
      final containers = scan.depositCents ~/ voltaDepositCents;
      byProduct.update(
        eanKey(scan.product.ean),
        (e) => (product: e.product, containers: e.containers + containers),
        ifAbsent: () => (product: scan.product, containers: containers),
      );
    }
    // The map is in most-recent-first order; its index breaks ties, since
    // List.sort isn't stable.
    final ranked = byProduct.values.indexed.toList()
      ..sort(
        (a, b) => b.$2.containers != a.$2.containers
            ? b.$2.containers.compareTo(a.$2.containers)
            : a.$1.compareTo(b.$1),
      );
    return [for (final (_, entry) in ranked) entry];
  }

  /// Reads the saved wallet. Called once at startup; from then on every
  /// change is saved.
  Future<void> load() async {
    final prefs = _prefs = await SharedPreferences.getInstance();
    _returnedCents = 0;
    _history.clear();
    _atHome = 0;
    final saved = prefs.getString(_key);
    if (saved != null) {
      try {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        // Read before the scans, so broken scans don't lose the returned total.
        _returnedCents = (json['returnedCents'] as int?) ?? 0;
        final scans = _decodeScans(json);
        _history.addAll(scans.history);
        _atHome = scans.atHome;
      } catch (e) {
        // Unreadable data must not crash every launch: start with no scans.
        debugPrint('Wallet: ignoring saved scans that could not be read: $e');
      }
    }
    notifyListeners();
  }

  /// The whole wallet as JSON, exactly as it is saved on the phone.
  String toJsonString() => jsonEncode({
    'history': _history,
    'atHome': _atHome,
    'returnedCents': _returnedCents,
  });

  /// Replaces the whole wallet with [json] from [toJsonString], saves it if
  /// [load] has run, and notifies. Throws [FormatException] and changes
  /// nothing if [json] isn't an object with a 'history' list.
  void restore(String json) {
    final int returned;
    final ({List<Scan> history, int atHome}) scans;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      if (map['history'] is! List) throw const FormatException('no history');
      returned = (map['returnedCents'] as int?) ?? 0;
      scans = _decodeScans(map);
    } catch (e) {
      throw FormatException('Not a saved wallet: $e');
    }
    _history
      ..clear()
      ..addAll(scans.history);
    _atHome = scans.atHome;
    _returnedCents = returned;
    _changed();
  }

  // Shared by load and restore. Throws if the scan list can't be read; a
  // single unreadable scan is skipped.
  static ({List<Scan> history, int atHome}) _decodeScans(
    Map<String, dynamic> json,
  ) {
    // Wallets saved before the history existed only have the scans at home,
    // all of them still there.
    final entries = (json['history'] ?? json['scans']) as List;
    final savedAtHome =
        ((json['atHome'] as int?) ??
                (json.containsKey('history') ? 0 : entries.length))
            .clamp(0, entries.length);
    var atHome = savedAtHome;
    final history = <Scan>[];
    for (final (i, entry) in entries.indexed) {
      try {
        history.add(Scan.fromJson(entry as Map<String, dynamic>));
      } catch (e) {
        // One unreadable scan mustn't cost the whole history.
        debugPrint('Wallet: skipping a saved scan that could not be read: $e');
        if (i < savedAtHome) atHome--;
      }
    }
    return (history: history, atHome: atHome);
  }

  /// Adds [scan] as the newest one.
  void add(Scan scan) {
    _history.insert(0, scan);
    _atHome++;
    _changed();
  }

  /// Removes the most recent scan (the Undo button), from the history too:
  /// it was a mistake. Does nothing when nothing is at home.
  void undoLast() {
    if (_atHome == 0) return;
    _history.removeAt(0);
    _atHome--;
    _changed();
  }

  /// Removes one container still at home, e.g. one that got damaged and won't
  /// be accepted. Like Undo it leaves the history too. Does nothing for a scan
  /// that isn't at home.
  void remove(Scan scan) {
    final i = _history.indexOf(scan);
    if (i < 0 || i >= _atHome) return;
    _history.removeAt(i);
    _atHome--;
    _changed();
  }

  /// Empties the wallet after a return, adding its balance to [returnedCents].
  /// The scans stay in [history]. Does nothing when empty.
  void reset() {
    if (_atHome == 0) return;
    _returnedCents += balanceCents;
    _atHome = 0;
    _changed();
  }

  void _changed() {
    _save();
    notifyListeners();
  }

  // shortcut: whole wallet rewritten as one JSON string per change, move to sqflite if the history reaches thousands of scans
  void _save() {
    _prefs?.setString(_key, toJsonString());
  }
}
