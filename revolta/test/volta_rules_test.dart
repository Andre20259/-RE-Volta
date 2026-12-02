import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/models/product.dart';

int deposit(
  ContainerType type,
  ContainerMaterial material,
  double liters, {
  bool symbol = true,
}) => describedDepositCents(
  type: type,
  material: material,
  liters: liters,
  hasVoltaSymbol: symbol,
);

Product described({
  ContainerType type = ContainerType.bottle,
  ContainerMaterial material = ContainerMaterial.plastic,
  double liters = 1.5,
  bool symbol = false,
}) => Product(
  ean: '5601234000016',
  name: 'Test',
  material: material,
  volumeLiters: liters,
  depositCents: 0,
  type: type,
  hasVoltaSymbol: symbol,
);

void main() {
  test('describedDepositCents', () {
    expect(deposit(ContainerType.bottle, ContainerMaterial.plastic, 1.5), 10);
    expect(deposit(ContainerType.can, ContainerMaterial.metal, 0.33), 10);
    expect(deposit(ContainerType.bottle, ContainerMaterial.plastic, 3.0), 10);
    expect(deposit(ContainerType.bottle, ContainerMaterial.plastic, 3.01), 0);
    expect(deposit(ContainerType.bottle, ContainerMaterial.glass, 0.75), 0);
    expect(deposit(ContainerType.carton, ContainerMaterial.plastic, 1.0), 0);
    expect(
      deposit(ContainerType.can, ContainerMaterial.metal, 0.33, symbol: false),
      0,
    );
  });

  test('isVoltaMaterial', () {
    expect(isVoltaMaterial(ContainerMaterial.plastic), isTrue);
    expect(isVoltaMaterial(ContainerMaterial.metal), isTrue);
    expect(isVoltaMaterial(ContainerMaterial.glass), isFalse);
    expect(isVoltaMaterial(ContainerMaterial.other), isFalse);
  });

  test('isVoltaSize', () {
    expect(isVoltaSize(3.0), isTrue);
    expect(isVoltaSize(3.01), isFalse);
  });

  test('a carton gets the carton sentence', () {
    expect(
      notVoltaReason(described(type: ContainerType.carton)),
      'Volta only takes bottles and cans, not cartons.',
    );
  });

  test('no symbol gets the symbol sentence', () {
    expect(
      notVoltaReason(described()),
      "It doesn't show the Volta symbol, so Volta machines won't take it.",
    );
  });

  test('glass, too big or a bundled product gets the general sentence', () {
    const general =
        'Volta only covers plastic bottles and metal cans up to 3 L.';
    expect(
      notVoltaReason(described(material: ContainerMaterial.glass)),
      general,
    );
    expect(notVoltaReason(described(liters: 5)), general);
    expect(
      notVoltaReason(
        const Product(
          ean: '5601163002716',
          name: 'Luso 7 L',
          material: ContainerMaterial.plastic,
          volumeLiters: 7,
          depositCents: 0,
        ),
      ),
      general,
    );
  });
}
