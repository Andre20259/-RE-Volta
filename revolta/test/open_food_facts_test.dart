import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/open_food_facts.dart';
import 'package:revolta/models/product.dart';

ProductSuggestion? parse(Map<String, dynamic> product) =>
    parseOpenFoodFacts({'status': 1, 'product': product});

void main() {
  test('a product Open Food Facts does not have gives nothing', () {
    expect(
      parseOpenFoodFacts({'status': 0, 'status_verbose': 'product not found'}),
      isNull,
    );
  });

  test('a can with full packaging data (real response)', () {
    final s = parse({
      'brands': 'Coca-Cola',
      'packaging': 'Metal,Recyclable Metals,Aluminium,Can,Drink can',
      'packaging_tags': [
        'en:metal',
        'en:recyclable-metals',
        'en:aluminium',
        'en:can',
        'en:drink-can',
      ],
      'product_name': 'Coca-Cola Zero Sugar',
      'quantity': '330 ml',
    })!;
    expect(s.name, 'Coca-Cola Zero Sugar'); // brand already in the name
    expect(s.liters, 0.33);
    expect(s.type, ContainerType.can);
    expect(s.material, ContainerMaterial.metal);
  });

  test('only a name and brand (real response): the rest stays empty', () {
    final s = parse({
      'brands': 'Fuze Tea',
      'product_name': 'Chá Verde Lima e Menta',
      'product_name_pt': 'Chá Verde Lima e Menta',
    })!;
    expect(s.name, 'Chá Verde Lima e Menta Fuze Tea');
    expect(s.liters, isNull);
    expect(s.type, isNull);
    expect(s.material, isNull);
  });

  test('sizes in ml, cl and L, with commas and multipacks', () {
    expect(parse({'quantity': '1500 ml'})!.liters, 1.5);
    expect(parse({'quantity': '1,5 L'})!.liters, 1.5);
    expect(parse({'quantity': '6 x 33 cl'})!.liters, 0.33);
    expect(parse({'quantity': '500 g', 'product_name': 'x'})!.liters, isNull);
  });

  test('a glass bottle with a plastic cap is glass', () {
    final s = parse({
      'packaging_tags': ['en:plastic-cap', 'en:glass-bottle'],
    })!;
    expect(s.type, ContainerType.bottle);
    expect(s.material, ContainerMaterial.glass);
  });

  test('Portuguese packaging text and cartons', () {
    final pt = parse({'packaging': 'Garrafa de plástico'})!;
    expect(pt.type, ContainerType.bottle);
    expect(pt.material, ContainerMaterial.plastic);
    expect(
      parse({
        'packaging_tags': ['en:tetra-pak', 'en:carton'],
      })!.type,
      ContainerType.carton,
    );
  });

  test('which name and brand are used', () {
    expect(
      parse({'product_name': 'Iced Tea', 'product_name_pt': 'Chá Gelado'})!
          .name,
      'Chá Gelado',
    );
    expect(parse({'brands': 'Sumol, Compal'})!.name, 'Sumol');
    expect(
      parse({'product_name': 'sumol ananás', 'brands': 'Sumol'})!.name,
      'sumol ananás',
    );
    final long = 'Bebida refrigerante sem gás de chá preto com sumo de limão';
    expect(parse({'product_name': long, 'brands': 'Lipton'})!.name, long);
    expect(
      parse({'product_name': 'x' * 61, 'quantity': '1 L'})!.name,
      isNull, // left for the person rather than cut in half
    );
  });

  test('sizes round to whole millilitres and stay in the form range', () {
    expect(parse({'quantity': '33,3 cl'})!.liters, 0.333);
    expect(parse({'quantity': '1,5 litros'})!.liters, 1.5);
    expect(parse({'quantity': '1 litro'})!.liters, 1.0);
    expect(parse({'quantity': '24 l', 'product_name': 'x'})!.liters, isNull);
    expect(parse({'quantity': '0 ml', 'product_name': 'x'})!.liters, isNull);
  });

  test('which type and material win when tags disagree', () {
    final crownCap = parse({
      'packaging_tags': ['en:glass-bottle', 'en:metal-cap'],
    })!;
    expect(crownCap.material, ContainerMaterial.glass);
    expect(parse({'packaging': 'can'})!.material, ContainerMaterial.metal);
    expect(parse({'packaging': 'Lata'})!.material, ContainerMaterial.metal);
    expect(parse({'packaging': 'bottle, can'})!.type, ContainerType.can);
    expect(
      parse({'packaging': 'garrafa de plastico'})!.material,
      ContainerMaterial.plastic,
    );
  });

  testWidgets('a failed request gives nothing instead of throwing', (
    tester,
  ) async {
    // flutter_test answers every HTTP request with 400.
    expect(await lookupOpenFoodFacts('5601234000016'), isNull);
  });

  test('nothing the form asks for gives nothing', () {
    expect(
      parse({
        'packaging': 'Unknown packaging',
        'packaging_tags': ['en:unknown-packaging'],
      }),
      isNull,
    );
  });
}
