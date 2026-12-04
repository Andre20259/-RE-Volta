import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/state/wallet.dart';

const bottle = Product(
  ean: '5601163108715',
  name: 'Água 1 L',
  material: ContainerMaterial.plastic,
  volumeLiters: 1,
  depositCents: 10,
);

const sixPack = Product(
  ean: '5601163101129',
  name: 'Pack 6 0,5 L',
  material: ContainerMaterial.plastic,
  volumeLiters: 0.5,
  depositCents: 60,
);

Scan scanOf(Product p) => Scan(
  product: p,
  scannedAt: DateTime(2026, 12, 2),
  depositCents: p.depositCents,
);

void main() {
  test('remove takes one container off, wherever it is in the list', () {
    final first = scanOf(bottle);
    final middle = scanOf(sixPack);
    final last = scanOf(bottle);
    final w = Wallet()
      ..add(first)
      ..add(middle)
      ..add(last)
      ..remove(middle);
    expect(w.scans, [last, first]);
    expect(w.balanceCents, 20);
    expect(w.containerCount, 2);
    expect(w.history, [last, first]); // gone from the history too, like Undo
    expect(w.returnedCents, 0);
  });

  test('remove ignores scans that are not at home', () {
    final returned = scanOf(bottle);
    final w = Wallet()
      ..add(returned)
      ..reset();
    var notified = 0;
    w.addListener(() => notified++);
    w
      ..remove(returned) // already returned: stays in the history
      ..remove(scanOf(bottle)); // never in this wallet
    expect(w.history, [returned]);
    expect(w.returnedCents, 10);
    expect(notified, 0);
  });

  test('a removal survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final keep = scanOf(bottle);
    final damaged = scanOf(sixPack);
    final w = Wallet();
    await w.load();
    w
      ..add(keep)
      ..add(damaged)
      ..remove(damaged);

    final restarted = Wallet();
    await restarted.load();
    expect(restarted.scans.single.product.ean, bottle.ean);
    expect(restarted.balanceCents, 10);
  });
}
