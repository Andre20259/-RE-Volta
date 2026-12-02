import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/models/product.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = Catalog();

  test('a Volta bottle has a 10 cent deposit', () async {
    final product = await catalog.lookup('5601163108715');
    expect(product?.depositCents, 10);
    expect(product?.material, ContainerMaterial.plastic);
    expect(isVolta(product!), isTrue);
  });

  test('a multipack carries the whole pack deposit', () async {
    expect((await catalog.lookup('5601163101129'))?.depositCents, 60);
  });

  test('a known product without deposit is not Volta', () async {
    final jug = await catalog.lookup('5601163002716'); // Luso 7 L jug
    expect(jug, isNotNull);
    expect(isVolta(jug!), isFalse);
  });

  test('leading zeros are ignored', () async {
    // Stored without its leading zero; a scanner reads the padded code.
    expect(await catalog.lookup('031200041043'), isNotNull);
    expect(await catalog.lookup('0031200041043'), isNotNull);
  });

  test('an unknown code is null', () async {
    expect(await catalog.lookup('1234567890123'), isNull);
  });
}
