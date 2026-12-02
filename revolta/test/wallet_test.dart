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
