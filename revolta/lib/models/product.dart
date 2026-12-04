/// What a drink container is made of. Its translated labels are in
/// lib/utils/format.dart.
enum ContainerMaterial { plastic, metal, glass, other }

/// How a person describes the container. lata / pacote / garrafa.
enum ContainerType { can, carton, bottle }

/// A drink product, identified by its barcode.
class Product {
  const Product({
    required this.ean,
    required this.name,
    required this.material,
    required this.volumeLiters,
    required this.depositCents,
    this.type,
    this.hasVoltaSymbol,
  });

  /// Reads a row of assets/products.json (also how the wallet saves it and
  /// how a shared product is read back).
  factory Product.fromJson(Map<String, dynamic> json) => Product(
    ean: json['ean'] as String,
    name: json['name'] as String,
    material: ContainerMaterial.values.byName(json['material'] as String),
    volumeLiters: (json['liters'] as num).toDouble(),
    depositCents: json['depositCents'] as int,
    type: json['type'] == null
        ? null
        : ContainerType.values.byName(json['type'] as String),
    hasVoltaSymbol: json['hasVoltaSymbol'] as bool?,
  );

  Map<String, dynamic> toJson() => {
    'ean': ean,
    'name': name,
    'material': material.name,
    'liters': volumeLiters,
    'depositCents': depositCents,
    'type': ?type?.name,
    'hasVoltaSymbol': ?hasVoltaSymbol,
  };

  /// EAN-13 barcode number.
  final String ean;

  /// Display name, including the size, e.g. "Água mineral 1.5 L".
  final String name;

  final ContainerMaterial material;
  final double volumeLiters;

  /// Deposit charged with it at the shop, in cents (0 when there is none).
  /// A multipack's code carries the whole pack's deposit, e.g. 60 for 6.
  final int depositCents;

  /// The person's answer; null for bundled-list products.
  final ContainerType? type;

  /// The person's answer; null for bundled-list products.
  final bool? hasVoltaSymbol;
}

/// What Open Food Facts knows about a barcode, used to pre-fill the
/// "Product not found" form. Any field may be missing.
class ProductSuggestion {
  const ProductSuggestion({this.name, this.liters, this.type, this.material});

  final String? name;
  final double? liters;
  final ContainerType? type;
  final ContainerMaterial? material;
}
