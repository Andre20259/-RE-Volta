import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/scan_service.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/state/wallet.dart';

/// A shared database that fails on every call, like Firestore with no network.
class _BrokenContributions implements Contributions {
  int lookups = 0;

  @override
  Future<Product?> lookup(String ean) {
    lookups++;
    throw StateError('offline');
  }

  @override
  void add(Product product) => throw StateError('offline');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = Catalog();
  late MemoryContributions contributions;
  late Wallet wallet;
  late ScanService service;

  setUp(() {
    contributions = MemoryContributions();
    wallet = Wallet();
    service = ScanService(
      catalog: catalog,
      contributions: contributions,
      wallet: wallet,
      suggest: (_) async => null,
    );
  });

  test(
    'an unknown valid code carries the Open Food Facts suggestion',
    () async {
      final asked = <String>[];
      final s = ScanService(
        catalog: catalog,
        contributions: contributions,
        wallet: wallet,
        suggest: (ean) async {
          asked.add(ean);
          return const ProductSuggestion(name: 'Pepsi');
        },
      );
      final result = await s.submit('5601234000016') as UnknownProductResult;
      expect(result.suggestion?.name, 'Pepsi');
      // Known codes and bad check digits never reach Open Food Facts.
      await s.submit('5601163108715');
      await s.submit('1234567890123');
      expect(asked, ['5601234000016']);
    },
  );

  ScanResult addCan({required bool symbol, String ean = '5601234000016'}) =>
      service.addProduct(
        ean: ean,
        name: '  Cola lata 33 cl ',
        liters: 0.33,
        type: ContainerType.can,
        material: ContainerMaterial.metal,
        hasVoltaSymbol: symbol,
      );

  test('the shared database wins over the bundled file', () async {
    contributions.add(
      const Product(
        ean: '5601163108715',
        name: 'Corrected in the database',
        material: ContainerMaterial.glass,
        volumeLiters: 1,
        depositCents: 0,
      ),
    );
    final result = await service.submit('5601163108715');
    expect(
      (result as NotVoltaResult).product.name,
      'Corrected in the database',
    );
  });

  test('the bundled file answers when the database has nothing', () async {
    // Same as offline: the Firestore lookup returns null on any failure.
    final result = await service.submit('5601163108715');
    expect((result as VoltaResult).scan.depositCents, 10);
  });

  test(
    'without Firebase set up, shared products fall back to memory',
    () async {
      expect(await openContributions(), isA<MemoryContributions>());
    },
  );

  test('a valid code nobody added is unknown', () async {
    expect(await service.submit('5601234000016'), isA<UnknownProductResult>());
  });

  test(
    'a described Volta can credits the wallet, also when scanned again',
    () async {
      final added = addCan(symbol: true);
      expect(added, isA<VoltaResult>());
      final scan = (added as VoltaResult).scan;
      expect(scan.depositCents, 10);
      expect(scan.product.name, 'Cola lata 33 cl');
      expect(wallet.balanceCents, 10);

      expect(await service.submit('5601234000016'), isA<VoltaResult>());
      expect(wallet.balanceCents, 20);
    },
  );

  test('a described can without the symbol is not Volta', () async {
    expect(addCan(symbol: false), isA<NotVoltaResult>());
    expect(wallet.balanceCents, 0);
    expect(await service.submit('5601234000016'), isA<NotVoltaResult>());
    expect(wallet.balanceCents, 0);
  });

  test('an added product is found with or without leading zeros', () async {
    addCan(symbol: true, ean: '036000291452');
    expect(await service.submit('0036000291452'), isA<VoltaResult>());
  });

  test('the first description of a barcode wins', () async {
    addCan(symbol: true);
    addCan(symbol: false);
    expect(await service.submit('5601234000016'), isA<VoltaResult>());
  });

  test('invalid codes never reach the shared database', () async {
    final broken = _BrokenContributions();
    final s = ScanService(
      catalog: catalog,
      contributions: broken,
      wallet: wallet,
      suggest: (_) async => null,
    );
    expect(await s.submit('1234567890123'), isA<UnknownProductResult>());
    expect(await s.submit('0000000000000'), isA<UnknownProductResult>());
    expect(broken.lookups, 0);
  });

  test('a described product keeps its answers through toJson/fromJson', () {
    final product = (addCan(symbol: true) as VoltaResult).scan.product;
    final json = product.toJson();
    expect(json['type'], 'can');
    expect(json['hasVoltaSymbol'], true);
    final back = Product.fromJson(json);
    expect(back.type, ContainerType.can);
    expect(back.hasVoltaSymbol, isTrue);
    expect(back.depositCents, 10);
  });

  test('a bundled product keeps exactly its five keys', () async {
    final product = await catalog.lookup('5601163108715');
    expect(product!.toJson().keys, [
      'ean',
      'name',
      'material',
      'liters',
      'depositCents',
    ]);
  });
}
