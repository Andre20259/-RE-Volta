import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/data/account.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/state/account_sync.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';

const bottle = Product(
  ean: '5601163108715',
  name: 'Água 1,5 L',
  material: ContainerMaterial.plastic,
  volumeLiters: 1.5,
  depositCents: 10,
);

const sixPack = Product(
  ean: '5601163101129',
  name: 'Cerveja Pack 6 0,33 L',
  material: ContainerMaterial.metal,
  volumeLiters: 0.33,
  depositCents: 60,
);

Scan scanOf(Product p) => Scan(
  product: p,
  scannedAt: DateTime(2026, 11, 30, 14, 2),
  depositCents: p.depositCents,
);

/// €0.70 returned, then a bottle at home: €0.10.
Wallet phoneWallet(Wallet w) => w
  ..add(scanOf(bottle))
  ..add(scanOf(sixPack))
  ..reset()
  ..add(scanOf(bottle));

/// The same €0.70 returned (one side was copied from the other), then a
/// 6-pack at home: €0.60.
Wallet accountWallet() => Wallet()
  ..add(scanOf(bottle))
  ..add(scanOf(sixPack))
  ..reset()
  ..add(scanOf(sixPack));

Map<String, dynamic> backupOf(Wallet w, {int updatedAt = 1000}) => {
  'wallet': w.toJsonString(),
  'themeMode': 'dark',
  'languageCode': 'pt',
  'updatedAt': updatedAt,
};

int returnedIn(Map<String, dynamic>? backup) =>
    (jsonDecode(backup!['wallet'] as String) as Map)['returnedCents'] as int;

/// What main() has: a loaded wallet and settings, then start().
Future<({Wallet wallet, Settings settings, AccountSync sync})> phone(
  Account? account, {
  Map<String, Object> saved = const {},
  void Function(Wallet)? scans,
  bool start = true,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final wallet = Wallet();
  await wallet.load();
  scans?.call(wallet);
  final settings = Settings();
  await settings.load();
  final sync = AccountSync(
    account: account,
    wallet: wallet,
    settings: settings,
  );
  if (start) await sync.start();
  return (wallet: wallet, settings: settings, sync: sync);
}

Future<bool?> neverAsked(Wallet account, Wallet phone) =>
    fail('chooseAccount must not be called');

Future<int?> savedUpdatedAt() async =>
    (await SharedPreferences.getInstance()).getInt('backupUpdatedAt');

/// Counts reads, which answer once [gate] completes with the backup as it
/// was when read() was called (writes meanwhile replace [backup], not it).
class SlowAccount extends MemoryAccount {
  SlowAccount({super.email, super.backup});
  int reads = 0;
  final gate = Completer<void>();

  @override
  Future<Map<String, dynamic>?> read() async {
    reads++;
    final asked = await super.read();
    await gate.future;
    return asked;
  }
}

void main() {
  group('signIn', () {
    test('no account answers unavailable and changes nothing', () async {
      final p = await phone(null, scans: phoneWallet);
      final before = p.wallet.toJsonString();
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.unavailable,
      );
      expect(p.sync.email, isNull);
      expect(p.wallet.toJsonString(), before);
    });

    test('cancelling the picker stays signed out', () async {
      final account = MemoryAccount(signInResult: SignInResult.cancelled);
      final p = await phone(account, scans: phoneWallet);
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.cancelled,
      );
      expect(p.sync.email, isNull);
      p.wallet.add(scanOf(bottle));
      expect(account.writes, 0);
    });

    test('an unreachable backup fails and signs out again', () async {
      final account = MemoryAccount(readFails: true);
      final p = await phone(account, scans: phoneWallet);
      final before = p.wallet.toJsonString();
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.failed,
      );
      expect(account.email, isNull);
      expect(p.sync.email, isNull);
      expect(p.wallet.toJsonString(), before);
      p.wallet.add(scanOf(bottle));
      expect(account.writes, 0);
    });

    test('no backup yet: the phone\'s copy is uploaded', () async {
      final account = MemoryAccount();
      final p = await phone(account, scans: phoneWallet);
      p.settings.setThemeMode(ThemeMode.light);
      var notified = 0;
      p.sync.addListener(() => notified++);
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.signedIn,
      );
      expect(notified, 1);
      expect(p.sync.email, 'person@example.com');
      expect(account.writes, 1);
      expect(account.backup!['wallet'], p.wallet.toJsonString());
      expect(account.backup!['themeMode'], 'light');
      expect(account.backup!['languageCode'], isNull);
      expect(account.backup!['updatedAt'], isA<int>());
      expect(await savedUpdatedAt(), account.backup!['updatedAt']);
    });

    test('an unreadable backup wallet is replaced by the phone\'s', () async {
      final account = MemoryAccount(
        backup: {'wallet': '{"broken"', 'updatedAt': 1},
      );
      final p = await phone(account, scans: phoneWallet);
      final before = p.wallet.toJsonString();
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.signedIn,
      );
      expect(p.wallet.toJsonString(), before);
      expect(account.backup!['wallet'], before);
    });

    test('an empty phone takes the backup without asking', () async {
      final backup = backupOf(accountWallet(), updatedAt: 1234);
      final account = MemoryAccount(backup: backup);
      final p = await phone(account);
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.signedIn,
      );
      expect(p.wallet.toJsonString(), backup['wallet']);
      expect(p.wallet.balanceCents, 60);
      expect(p.wallet.returnedCents, 70);
      expect(p.settings.themeMode, ThemeMode.dark);
      expect(p.settings.locale, const Locale('pt'));
      expect(account.writes, 0); // an apply writes nothing
      expect(await savedUpdatedAt(), 1234);
      // Saved on the phone too.
      final restarted = Wallet();
      await restarted.load();
      expect(restarted.toJsonString(), backup['wallet']);
    });

    test(
      'a backup without updatedAt still marks the phone reconciled',
      () async {
        final account = MemoryAccount(
          backup: {'wallet': accountWallet().toJsonString()},
        );
        final p = await phone(account);
        await p.sync.signIn(chooseAccount: neverAsked);
        expect(p.wallet.balanceCents, 60);
        expect(await savedUpdatedAt(), 0);
      },
    );

    test('overlapping sign-ins run the flow once', () async {
      final account = SlowAccount();
      final p = await phone(account, scans: phoneWallet);
      final first = p.sync.signIn(chooseAccount: neverAsked);
      final second = p.sync.signIn(chooseAccount: neverAsked);
      expect(second, same(first));
      await pumpEventQueue();
      account.gate.complete();
      expect(await first, SignInResult.signedIn);
      expect(await second, SignInResult.signedIn);
      expect(account.reads, 1);
      expect(account.writes, 1);

      // Finished, so a later call runs again.
      await p.sync.signOut();
      await p.sync.signIn(chooseAccount: neverAsked);
      expect(account.reads, 2);
    });

    test(
      'the app dying during sign-in never costs the phone\'s wallet',
      () async {
        // A key left from an earlier sign-in must not count either.
        final account = MemoryAccount(
          backup: backupOf(accountWallet(), updatedAt: 2000),
        );
        final p = await phone(
          account,
          saved: {'backupUpdatedAt': 500},
          scans: phoneWallet,
        );
        final before = p.wallet.toJsonString();
        // The which-wallet dialog stays open: Firebase is signed in, nothing
        // reconciled yet. Then the app is killed.
        unawaited(
          p.sync.signIn(chooseAccount: (_, _) => Completer<bool?>().future),
        );
        await pumpEventQueue();
        expect(account.email, isNotNull);

        final wallet = Wallet();
        await wallet.load();
        final settings = Settings();
        await settings.load();
        final restarted = AccountSync(
          account: account,
          wallet: wallet,
          settings: settings,
        );
        await restarted.start();
        expect(wallet.toJsonString(), before);
        expect(wallet.returnedCents, 70);
        expect(settings.themeMode, ThemeMode.system);
        expect(account.email, isNull);
        expect(restarted.email, isNull);
        expect(account.writes, 0);
        wallet.add(scanOf(bottle));
        expect(account.writes, 0);
      },
    );

    test('the same wallet on both sides isn\'t asked about', () async {
      final account = MemoryAccount(backup: backupOf(phoneWallet(Wallet())));
      final p = await phone(account, scans: phoneWallet);
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.signedIn,
      );
      expect(account.writes, 1);
      expect(p.wallet.returnedCents, 70);
      expect(returnedIn(account.backup), 70);
    });

    test('an empty account wallet takes the phone\'s', () async {
      final account = MemoryAccount(backup: backupOf(Wallet()));
      final p = await phone(account, scans: phoneWallet);
      expect(
        await p.sync.signIn(chooseAccount: neverAsked),
        SignInResult.signedIn,
      );
      expect(account.backup!['wallet'], p.wallet.toJsonString());
      expect(p.settings.themeMode, ThemeMode.system); // the phone's settings
    });

    group('different wallets ask once', () {
      Future<
        ({
          ({Wallet wallet, Settings settings, AccountSync sync}) p,
          MemoryAccount account,
          SignInResult result,
          int asked,
          String phoneBefore,
        })
      >
      choose(bool? answer) async {
        final account = MemoryAccount(backup: backupOf(accountWallet()));
        final p = await phone(account, scans: phoneWallet);
        final phoneBefore = p.wallet.toJsonString();
        var asked = 0;
        final result = await p.sync.signIn(
          chooseAccount: (a, ph) async {
            asked++;
            expect(a.balanceCents, 60);
            expect(a.returnedCents, 70);
            expect(ph.balanceCents, 10);
            expect(ph.returnedCents, 70);
            return answer;
          },
        );
        return (
          p: p,
          account: account,
          result: result,
          asked: asked,
          phoneBefore: phoneBefore,
        );
      }

      test('true takes the account\'s copy', () async {
        final r = await choose(true);
        expect(r.asked, 1);
        expect(r.result, SignInResult.signedIn);
        expect(r.p.wallet.toJsonString(), accountWallet().toJsonString());
        expect(r.p.wallet.returnedCents, 70);
        expect(r.p.settings.themeMode, ThemeMode.dark);
        expect(r.account.writes, 0);
      });

      test('false uploads the phone\'s copy', () async {
        final r = await choose(false);
        expect(r.asked, 1);
        expect(r.result, SignInResult.signedIn);
        expect(r.p.wallet.toJsonString(), r.phoneBefore);
        expect(r.account.writes, 1);
        expect(r.account.backup!['wallet'], r.phoneBefore);
        expect(returnedIn(r.account.backup), 70);
        expect(r.account.backup!['themeMode'], 'system');
      });

      test('dismissing signs out and changes nothing', () async {
        final r = await choose(null);
        expect(r.asked, 1);
        expect(r.result, SignInResult.cancelled);
        expect(r.account.email, isNull);
        expect(r.p.sync.email, isNull);
        expect(r.p.wallet.toJsonString(), r.phoneBefore);
        expect(r.p.wallet.returnedCents, 70);
        expect(r.account.writes, 0);
        r.p.wallet.add(scanOf(bottle));
        expect(r.account.writes, 0);
      });
    });
  });

  test(
    'while signed in every change writes once, no-ops write nothing',
    () async {
      final account = MemoryAccount();
      final p = await phone(account);
      await p.sync.signIn(chooseAccount: neverAsked);
      var writes = account.writes;
      var updatedAt = account.backup!['updatedAt'] as int;
      void expectOneWrite(String what) {
        expect(account.writes, writes + 1, reason: what);
        final at = account.backup!['updatedAt'] as int;
        expect(at, greaterThanOrEqualTo(updatedAt), reason: what);
        expect(account.backup!['wallet'], p.wallet.toJsonString());
        writes = account.writes;
        updatedAt = at;
      }

      p.wallet.add(scanOf(bottle));
      expectOneWrite('add');
      p.wallet.add(scanOf(sixPack));
      expectOneWrite('add');
      p.wallet.undoLast();
      expectOneWrite('undoLast');
      p.wallet.remove(p.wallet.scans.single);
      expectOneWrite('remove');
      p.wallet.add(scanOf(sixPack));
      expectOneWrite('add');
      p.wallet.reset();
      expectOneWrite('reset');
      expect(returnedIn(account.backup), 60);
      p.settings.setThemeMode(ThemeMode.dark);
      expectOneWrite('setThemeMode');
      expect(account.backup!['themeMode'], 'dark');
      p.settings.setLocale(const Locale('en'));
      expectOneWrite('setLocale');
      expect(account.backup!['languageCode'], 'en');
      expect(await savedUpdatedAt(), updatedAt);

      p.wallet
        ..undoLast() // nothing at home
        ..reset()
        ..reset();
      p.settings
        ..markTourSeen(Tour.wallet)
        ..resetTours();
      expect(account.writes, writes);
    },
  );

  test('signing out keeps everything and stops backing up', () async {
    final account = MemoryAccount();
    final p = await phone(account, scans: phoneWallet);
    await p.sync.signIn(chooseAccount: neverAsked);
    final before = p.wallet.toJsonString();
    final writes = account.writes;
    var notified = 0;
    p.sync.addListener(() => notified++);

    expect(await savedUpdatedAt(), isNotNull);
    await p.sync.signOut();
    expect(notified, 1);
    expect(p.sync.email, isNull);
    expect(account.email, isNull);
    expect(await savedUpdatedAt(), isNull);
    expect(p.wallet.toJsonString(), before);
    expect(p.wallet.returnedCents, 70);

    p.wallet.add(scanOf(bottle));
    p.settings.setThemeMode(ThemeMode.dark);
    expect(account.writes, writes);
  });

  test('disposed, changes no longer reach the account', () async {
    final account = MemoryAccount();
    final p = await phone(account);
    await p.sync.signIn(chooseAccount: neverAsked);
    final writes = account.writes;
    p.sync.dispose();
    p.wallet.add(scanOf(bottle));
    expect(account.writes, writes);
  });

  group('start', () {
    test('a newer backup replaces the phone\'s copy', () async {
      final backup = backupOf(accountWallet(), updatedAt: 2000);
      final account = MemoryAccount(email: 'me@example.com', backup: backup);
      final p = await phone(
        account,
        saved: {'backupUpdatedAt': 1000},
        scans: phoneWallet,
      );
      expect(p.sync.email, 'me@example.com');
      expect(p.wallet.toJsonString(), backup['wallet']);
      expect(p.wallet.returnedCents, 70);
      expect(p.settings.locale, const Locale('pt'));
      expect(account.writes, 0);
      expect(await savedUpdatedAt(), 2000);
    });

    test('an older backup is overwritten with the phone\'s', () async {
      final account = MemoryAccount(
        email: 'me@example.com',
        backup: backupOf(accountWallet(), updatedAt: 2000),
      );
      final p = await phone(
        account,
        saved: {'backupUpdatedAt': 3000},
        scans: phoneWallet,
      );
      expect(account.writes, 1);
      expect(account.backup!['wallet'], p.wallet.toJsonString());
      expect(p.wallet.balanceCents, 10);
      expect(returnedIn(account.backup), 70);
    });

    test('the same updatedAt changes nothing', () async {
      final backup = backupOf(accountWallet(), updatedAt: 2000);
      final account = MemoryAccount(email: 'me@example.com', backup: backup);
      final p = await phone(
        account,
        saved: {'backupUpdatedAt': 2000},
        scans: phoneWallet,
      );
      expect(account.writes, 0);
      expect(p.wallet.balanceCents, 10);
    });

    test(
      'no backup (deleted in the console): the phone\'s is uploaded',
      () async {
        final account = MemoryAccount(email: 'me@example.com');
        final p = await phone(
          account,
          saved: {'backupUpdatedAt': 1000},
          scans: phoneWallet,
        );
        expect(account.writes, 1);
        expect(account.backup!['wallet'], p.wallet.toJsonString());
      },
    );

    test('unreachable keeps the phone\'s copy without throwing', () async {
      final account = MemoryAccount(
        email: 'me@example.com',
        backup: backupOf(accountWallet(), updatedAt: 2000),
        readFails: true,
      );
      final p = await phone(
        account,
        saved: {'backupUpdatedAt': 1000},
        scans: phoneWallet,
      );
      expect(p.wallet.balanceCents, 10);
      expect(p.settings.themeMode, ThemeMode.system);
      expect(account.writes, 0);
      // Still signed in: later changes are queued for the account.
      expect(p.sync.email, 'me@example.com');
      p.wallet.add(scanOf(bottle));
      expect(account.writes, 1);
    });

    test('signed out: nothing is read', () async {
      final account = SlowAccount(
        backup: backupOf(accountWallet(), updatedAt: 2000),
      );
      final p = await phone(account, scans: phoneWallet);
      expect(account.reads, 0);
      expect(p.sync.email, isNull);
      expect(p.wallet.balanceCents, 10);
      p.wallet.add(scanOf(bottle));
      expect(account.writes, 0);
    });

    test('a corrupt backup wallet keeps the phone\'s', () async {
      final account = MemoryAccount(
        email: 'me@example.com',
        backup: {'wallet': 42, 'updatedAt': 9999},
      );
      final p = await phone(
        account,
        saved: {'backupUpdatedAt': 1000},
        scans: phoneWallet,
      );
      expect(p.wallet.balanceCents, 10);
      expect(p.wallet.returnedCents, 70);
      expect(p.settings.themeMode, ThemeMode.system);
    });

    test('a scan made while the backup is read is backed up', () async {
      // The read answers with the account's copy from 2000, newer than the
      // phone's saved 1000.
      final account = SlowAccount(
        email: 'me@example.com',
        backup: backupOf(accountWallet(), updatedAt: 2000),
      );
      final p = await phone(
        account,
        saved: {'backupUpdatedAt': 1000},
        scans: phoneWallet,
        start: false,
      );
      final started = p.sync.start();
      await pumpEventQueue();
      expect(account.reads, 1); // the read is pending
      p.wallet.add(scanOf(sixPack));
      expect(account.writes, 1);
      account.gate.complete();
      await started;
      // Compared with the phone's time after the read, the scan made it
      // newer than the backup's 2000, so the phone's €0.70 stays.
      expect(p.wallet.balanceCents, 70);
      expect(account.backup!['wallet'], p.wallet.toJsonString());
    });
  });
}
