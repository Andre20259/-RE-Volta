import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/models/scan.dart';

/// The containers waiting at home, the deposit they add up to, and the
/// all-time total already returned. Kept on the device once [load] has run.
class Wallet extends ChangeNotifier {
  // One key for scans and returnedCents, so Reset is saved in a single write:
  // with two keys, the app being killed between them lost the returned total.
  static const _key = 'wallet';

  final _scans = <Scan>[];
  int _returnedCents = 0;
  SharedPreferences? _prefs;

  /// Scanned containers, newest first.
  List<Scan> get scans => List.unmodifiable(_scans);

  /// Deposit waiting at home, in cents.
  int get balanceCents => _scans.fold(0, (sum, s) => sum + s.depositCents);

  /// Containers waiting at home; a 60-cent 6-pack scan counts as 6.
  int get containerCount => balanceCents ~/ voltaDepositCents;

  /// Deposit returned so far, in cents. Only [reset] adds to it.
  int get returnedCents => _returnedCents;

  /// Reads the saved wallet. Called once at startup; from then on every
  /// change is saved.
  Future<void> load() async {
    final prefs = _prefs = await SharedPreferences.getInstance();
    _returnedCents = 0;
    _scans.clear();
    final saved = prefs.getString(_key);
    if (saved != null) {
      try {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        // Read before the scans, so broken scans don't lose the returned total.
        _returnedCents = json['returnedCents'] as int;
        _scans.addAll(
          (json['scans'] as List).map(
            (e) => Scan.fromJson(e as Map<String, dynamic>),
          ),
        );
      } catch (e) {
        // Unreadable data must not crash every launch: start with no scans.
        debugPrint('Wallet: ignoring saved scans that could not be read: $e');
        _scans.clear();
      }
    }
    notifyListeners();
  }

  /// Adds [scan] as the newest one.
  void add(Scan scan) {
    _scans.insert(0, scan);
    _changed();
  }

  /// Removes the most recent scan (the Undo button). Does nothing when empty.
  void undoLast() {
    if (_scans.isEmpty) return;
    _scans.removeAt(0);
    _changed();
  }

  /// Empties the wallet after a return, adding its balance to [returnedCents].
  /// Does nothing when empty.
  void reset() {
    if (_scans.isEmpty) return;
    _returnedCents += balanceCents;
    _scans.clear();
    _changed();
  }

  void _changed() {
    _save();
    notifyListeners();
  }

  // shortcut: whole wallet rewritten as one JSON string per change, move to sqflite if wallets reach thousands of scans
  void _save() {
    _prefs?.setString(
      _key,
      jsonEncode({'scans': _scans, 'returnedCents': _returnedCents}),
    );
  }
}
