import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/data/account.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';

/// Keeps the optional account's backup (users/{uid}) and this phone's wallet
/// and settings the same while signed in. Signed out, nothing leaves the
/// phone.
class AccountSync extends ChangeNotifier {
  AccountSync({
    required this._account,
    required this._wallet,
    required this._settings,
  }) {
    _wallet.addListener(_changed);
    _settings.addListener(_changed);
  }

  // When this phone's wallet or settings last changed, or took the backup's.
  static const _updatedAtKey = 'backupUpdatedAt';

  final Account? _account;
  final Wallet _wallet;
  final Settings _settings;
  SharedPreferences? _prefs;
  // Signed in and reconciled: every change is backed up.
  bool _linked = false;
  // Taking the backup's copy: its notifications mustn't be pushed back.
  bool _applying = false;
  Future<SignInResult>? _signingIn;

  /// The signed-in person's email; null when signed out or when there is no
  /// account.
  String? get email => _linked ? _account?.email : null;

  /// Call once at startup, after the wallet and settings have loaded; don't
  /// await it (first frame not held up). Until it runs (as in widget tests),
  /// nothing is stored on the phone. If signed in: the account's copy
  /// replaces the phone's when its updatedAt is newer; the phone's copy is
  /// uploaded when it is newer. Unreachable: keeps the phone's copy. Signed
  /// in but never reconciled on this phone (no 'backupUpdatedAt'): signs out.
  /// Never throws.
  Future<void> start() async {
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      final account = _account;
      if (account == null || account.email == null) return;
      if (prefs.getInt(_updatedAtKey) == null) {
        // Signed in but never reconciled on this phone (the app died during
        // sign-in): any backup would look newer and wipe the phone's wallet.
        await account.signOut();
        return;
      }
      // Linked before the read, so a scan made meanwhile is still backed up.
      // shortcut: linked before/without a successful read, so this phone's next change overwrites a newer backup from another phone; add live sync or a merge if people use two phones
      _linked = true;
      notifyListeners();
      final backup = await account.read();
      if (!_linked) return; // signed out meanwhile
      // shortcut: "newer" uses phone clocks, fine for one person's phones; use server timestamps if clocks disagree
      final remote = backup?['updatedAt'];
      final remoteAt = remote is int ? remote : 0;
      final localAt = prefs.getInt(_updatedAtKey) ?? 0; // after the await
      if (_walletOf(backup) == null || localAt > remoteAt) {
        _upload();
      } else if (remoteAt > localAt) {
        _apply(backup!);
      }
    } catch (e) {
      debugPrint('Account: keeping this phone\'s copy, no backup read: $e');
    }
  }

  /// Signs in and reconciles. If the phone and the account both have a
  /// non-empty wallet and they differ, calls [chooseAccount] once: true = use
  /// the account's copy, false = keep this phone's and upload it, null
  /// (dialog dismissed) = sign out again and return cancelled. Never throws.
  /// A second call while one runs gets the first one's result.
  Future<SignInResult> signIn({
    required Future<bool?> Function(Wallet account, Wallet phone) chooseAccount,
  }) =>
      _signingIn ??= _signIn(chooseAccount)
          .whenComplete(() => _signingIn = null);

  Future<SignInResult> _signIn(
    Future<bool?> Function(Wallet account, Wallet phone) chooseAccount,
  ) async {
    final account = _account;
    if (account == null) return SignInResult.unavailable;
    // Set again only once reconciled; start() treats a missing key as signed
    // out, in case the app dies before then.
    _prefs?.remove(_updatedAtKey);
    final result = await account.signIn();
    if (result != SignInResult.signedIn) return result;
    final Map<String, dynamic>? backup;
    try {
      backup = await account.read();
    } catch (e) {
      // Never link without knowing what the account holds.
      debugPrint('Account: could not read the backup: $e');
      await account.signOut();
      return SignInResult.failed;
    }
    final accountWallet = _walletOf(backup);
    if (accountWallet == null) {
      _upload();
    } else if (_isEmpty(_wallet)) {
      _apply(backup!);
    } else if (_isEmpty(accountWallet) ||
        accountWallet.toJsonString() == _wallet.toJsonString()) {
      _upload();
    } else {
      // Scans have no id, so the two can't be merged: one side wins whole.
      switch (await chooseAccount(accountWallet, _wallet)) {
        case true:
          _apply(backup!);
        case false:
          _upload();
        case null:
          await account.signOut();
          return SignInResult.cancelled;
      }
    }
    _linked = true;
    notifyListeners();
    return SignInResult.signedIn;
  }

  /// Everything stays on the phone; later changes stay on the phone only.
  Future<void> signOut() async {
    _linked = false;
    _prefs?.remove(_updatedAtKey);
    await _account?.signOut();
    notifyListeners();
  }

  @override
  void dispose() {
    _wallet.removeListener(_changed);
    _settings.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (_linked && !_applying) _upload();
  }

  void _upload() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _prefs?.setInt(_updatedAtKey, now);
    _account?.write({
      'wallet': _wallet.toJsonString(),
      ..._settings.toJson(),
      'updatedAt': now,
    });
  }

  // Only called with a backup whose wallet _walletOf could read.
  void _apply(Map<String, dynamic> backup) {
    _applying = true;
    try {
      _wallet.restore(backup['wallet'] as String);
      _settings.restore(backup);
      final updatedAt = backup['updatedAt'];
      _prefs?.setInt(_updatedAtKey, updatedAt is int ? updatedAt : 0);
    } catch (e) {
      debugPrint('Account: keeping this phone\'s copy, backup unreadable: $e');
    } finally {
      _applying = false;
    }
  }

  // The backup's wallet, or null when there is none or it can't be read. Not
  // loaded, so restoring it saves nothing.
  static Wallet? _walletOf(Map<String, dynamic>? backup) {
    final json = backup?['wallet'];
    if (json is! String) return null;
    try {
      return Wallet()..restore(json);
    } on FormatException catch (e) {
      debugPrint('Account: ignoring a backup wallet that can\'t be read: $e');
      return null;
    }
  }

  // Settings alone never make a wallet worth asking about.
  static bool _isEmpty(Wallet w) => w.history.isEmpty && w.returnedCents == 0;
}
