import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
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

Scan scanOf(Product p, [DateTime? at]) => Scan(
  product: p,
  scannedAt: at ?? DateTime(2026, 11, 30, 14, 2, 7, 123),
  depositCents: p.depositCents,
);

void main() {
  test('a new wallet is empty', () {
    final w = Wallet();
    expect(w.balanceCents, 0);
    expect(w.containerCount, 0);
    expect(w.returnedCents, 0);
    expect(w.scans, isEmpty);
  });

  test('add puts the newest first and sums the balance', () {
    final w = Wallet();
    var notified = 0;
    w.addListener(() => notified++);
    w.add(scanOf(bottle));
    expect(w.balanceCents, 10);
    expect(w.containerCount, 1);
    w.add(scanOf(sixPack));
    expect(w.scans.map((s) => s.product.ean), [sixPack.ean, bottle.ean]);
    expect(w.balanceCents, 70);
    expect(w.containerCount, 7);
    expect(notified, 2);
  });

  test('undoLast removes only the newest scan', () {
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(sixPack))
      ..undoLast();
    expect(w.scans.single.product.ean, bottle.ean);
    expect(w.balanceCents, 10);
    expect(w.returnedCents, 0);
  });

  test('undoLast and reset on an empty wallet change nothing', () {
    final w = Wallet();
    var notified = 0;
    w.addListener(() => notified++);
    w.undoLast();
    w.reset();
    expect(w.scans, isEmpty);
    expect(w.balanceCents, 0);
    expect(w.returnedCents, 0);
    expect(notified, 0);
  });

  test('reset moves the balance into returnedCents', () {
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(sixPack))
      ..reset();
    expect(w.scans, isEmpty);
    expect(w.balanceCents, 0);
    expect(w.containerCount, 0);
    expect(w.returnedCents, 70);

    w.reset();
    expect(w.returnedCents, 70);

    w.add(scanOf(bottle));
    expect(w.returnedCents, 70);
    expect(w.balanceCents, 10);

    w.undoLast();
    expect(w.returnedCents, 70);
  });

  test('scans and returnedCents survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final w = Wallet();
    await w.load();
    w
      ..add(scanOf(bottle))
      ..add(scanOf(sixPack))
      ..reset();
    final at = DateTime(2026, 11, 29, 19, 30, 5, 42, 7);
    w
      ..add(scanOf(sixPack, at))
      ..add(scanOf(bottle))
      ..undoLast(); // the undo must be saved too

    final restarted = Wallet();
    await restarted.load();
    final scan = restarted.scans.single;
    expect(scan.product.ean, sixPack.ean);
    expect(scan.product.name, sixPack.name);
    expect(scan.product.material, sixPack.material);
    expect(scan.product.volumeLiters, sixPack.volumeLiters);
    expect(scan.depositCents, 60);
    expect(scan.scannedAt, at);
    expect(restarted.returnedCents, 70);
    expect(restarted.containerCount, 6);
    // The returned scans are still in the history; the undone one isn't.
    expect(restarted.history.map((s) => s.product.ean), [
      sixPack.ean,
      sixPack.ean,
      bottle.ean,
    ]);
  });

  test('Reset keeps the history; Undo removes from it', () {
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(sixPack))
      ..reset()
      ..add(scanOf(bottle));
    expect(w.history.length, 3);
    expect(w.scans.single.product.ean, bottle.ean);
    expect(w.history.first, same(w.scans.single));

    w.undoLast();
    expect(w.history.map((s) => s.product.ean), [sixPack.ean, bottle.ean]);
    expect(w.scans, isEmpty);
    // Nothing at home: Undo can't reach into what was already returned.
    w.undoLast();
    expect(w.history.length, 2);
    expect(w.returnedCents, 70);
  });

  test('a wallet saved before the history existed still loads', () async {
    SharedPreferences.setMockInitialValues({
      'wallet': jsonEncode({
        'scans': [scanOf(bottle)],
        'returnedCents': 30,
      }),
    });
    final w = Wallet();
    await w.load();
    expect(w.scans.single.product.ean, bottle.ean);
    expect(w.history.length, 1);
    expect(w.balanceCents, 10);
    expect(w.returnedCents, 30);
  });

  test('a saved atHome larger than the history is clamped', () async {
    SharedPreferences.setMockInitialValues({
      'wallet': jsonEncode({
        'history': [scanOf(bottle)],
        'atHome': 5,
        'returnedCents': 0,
      }),
    });
    final w = Wallet();
    await w.load();
    expect(w.scans.length, 1);
    expect(w.balanceCents, 10);
    // Without the clamp the second Undo would remove from an empty list.
    w
      ..undoLast()
      ..undoLast();
    expect(w.history, isEmpty);

    SharedPreferences.setMockInitialValues({
      'wallet': jsonEncode({
        'history': [scanOf(bottle)],
        'atHome': -1,
        'returnedCents': 10,
      }),
    });
    final negative = Wallet();
    await negative.load();
    expect(negative.scans, isEmpty);
    expect(negative.balanceCents, 0);
    expect(negative.history.length, 1);
  });

  test('one unreadable saved scan is skipped, not the whole history', () async {
    final bad = {'product': 'not a product'};
    SharedPreferences.setMockInitialValues({
      'wallet': jsonEncode({
        'history': [scanOf(bottle), bad, scanOf(sixPack), bad],
        'atHome': 2, // the bottle and the first bad one
        'returnedCents': 60,
      }),
    });
    final w = Wallet();
    await w.load();
    expect(w.history.map((s) => s.product.ean), [bottle.ean, sixPack.ean]);
    expect(w.scans.single.product.ean, bottle.ean);
    expect(w.balanceCents, 10);
    expect(w.returnedCents, 60);
  });

  test('a saved history without atHome counts nothing as at home', () async {
    SharedPreferences.setMockInitialValues({
      'wallet': jsonEncode({
        'history': [scanOf(bottle)],
      }),
    });
    final w = Wallet();
    await w.load();
    expect(w.history.length, 1);
    expect(w.scans, isEmpty);
    expect(w.returnedCents, 0);
  });

  test('mostConsumed counts containers, returned ones too', () {
    const cola = Product(
      ean: '5449000000996',
      name: 'Cola',
      material: ContainerMaterial.metal,
      volumeLiters: 0.33,
      depositCents: 10,
    );
    const agua = Product(
      ean: '5601234000016',
      name: 'Água',
      material: ContainerMaterial.plastic,
      volumeLiters: 0.5,
      depositCents: 10,
    );
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(sixPack))
      ..add(scanOf(bottle))
      ..reset()
      ..add(scanOf(cola))
      ..add(scanOf(agua));
    final ranked = w.mostConsumed;
    expect(ranked.map((e) => (e.product.name, e.containers)), [
      (sixPack.name, 6),
      (bottle.name, 2),
      ('Água', 1), // equal counts: most recently scanned first
      ('Cola', 1),
    ]);
  });

  test('mostConsumed merges a barcode with and without leading zeros, '
      'keeping the newest name', () {
    final renamed = Product(
      ean: '0${bottle.ean}',
      name: 'Água renamed',
      material: bottle.material,
      volumeLiters: bottle.volumeLiters,
      depositCents: 10,
    );
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(renamed));
    final only = w.mostConsumed.single;
    expect(only.product.name, 'Água renamed');
    expect(only.containers, 2);
  });

  test('mostConsumed ties stay newest first with many products', () {
    // Over 32 products, where Dart's List.sort stops keeping equal ones in
    // order, so the explicit tie-break matters.
    final w = Wallet();
    for (var i = 0; i < 40; i++) {
      w.add(
        scanOf(
          Product(
            ean: '${5600000000000 + i}',
            name: 'P$i',
            material: ContainerMaterial.plastic,
            volumeLiters: 0.5,
            depositCents: 10,
          ),
        ),
      );
    }
    expect(w.mostConsumed.map((e) => e.product.name), [
      for (var i = 39; i >= 0; i--) 'P$i',
    ]);
  });

  test(
    'corrupt saved scans give an empty wallet, returned total kept',
    () async {
      SharedPreferences.setMockInitialValues({
        'wallet': '{"returnedCents": 50, "scans": "not a list"}',
      });
      final w = Wallet();
      await w.load();
      expect(w.scans, isEmpty);
      expect(w.returnedCents, 50);
    },
  );

  test('an unreadable saved wallet starts empty instead of crashing', () async {
    SharedPreferences.setMockInitialValues({'wallet': 'not json'});
    final w = Wallet();
    await w.load();
    expect(w.scans, isEmpty);
    expect(w.returnedCents, 0);
  });

  test('toJsonString and restore round-trip the whole wallet', () {
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(sixPack))
      ..reset()
      ..add(scanOf(bottle, DateTime(2026, 12, 1, 9, 30)));
    final copy = Wallet()..add(scanOf(sixPack)); // replaced, not merged
    var notified = 0;
    copy.addListener(() => notified++);
    copy.restore(w.toJsonString());
    expect(notified, 1);
    expect(copy.toJsonString(), w.toJsonString());
    expect(copy.history.length, 3);
    expect(copy.scans.single.scannedAt, DateTime(2026, 12, 1, 9, 30));
    expect(copy.balanceCents, 10);
    expect(copy.returnedCents, 70);
  });

  test('restore skips one unreadable scan, like load', () {
    final w = Wallet()
      ..restore(
        jsonEncode({
          'history': [
            scanOf(bottle),
            {'product': 'not a product'},
            scanOf(sixPack),
          ],
          'atHome': 2, // the bottle and the bad one
          'returnedCents': 60,
        }),
      );
    expect(w.history.map((s) => s.product.ean), [bottle.ean, sixPack.ean]);
    expect(w.scans.single.product.ean, bottle.ean);
    expect(w.returnedCents, 60);
  });

  test('restoring bad input throws and changes nothing', () {
    final w = Wallet()
      ..add(scanOf(bottle))
      ..reset()
      ..add(scanOf(sixPack));
    final before = w.toJsonString();
    var notified = 0;
    w.addListener(() => notified++);
    for (final bad in [
      'not json',
      '[]',
      '"wallet"',
      jsonEncode({'scans': []}), // the old format isn't a backup
      jsonEncode({'history': 'not a list'}),
      jsonEncode({'history': [], 'returnedCents': 'lots'}),
      jsonEncode({'history': [], 'atHome': 'one'}),
    ]) {
      expect(() => w.restore(bad), throwsFormatException, reason: bad);
    }
    expect(w.toJsonString(), before);
    expect(notified, 0);
  });

  test('restoring an unloaded wallet saves nothing', () async {
    SharedPreferences.setMockInitialValues({});
    Wallet().restore((Wallet()..add(scanOf(bottle))).toJsonString());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('a restored loaded wallet survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final source = Wallet()
      ..add(scanOf(sixPack))
      ..reset()
      ..add(scanOf(bottle));
    final w = Wallet();
    await w.load();
    w.restore(source.toJsonString());

    final restarted = Wallet();
    await restarted.load();
    expect(restarted.toJsonString(), source.toJsonString());
    expect(restarted.balanceCents, 10);
    expect(restarted.returnedCents, 60);
  });

  test('the same bottle scanned twice counts as two containers', () {
    final w = Wallet()
      ..add(scanOf(bottle))
      ..add(scanOf(bottle));
    expect(w.containerCount, 2);
    expect(w.balanceCents, 20);
  });

  test('Product json round-trips with the products.json keys', () {
    final json = sixPack.toJson();
    expect(json.keys, ['ean', 'name', 'material', 'liters', 'depositCents']);
    expect(json['material'], 'metal');
    final back = Product.fromJson(json);
    expect(back.ean, sixPack.ean);
    expect(back.depositCents, 60);
  });
}
