/// What a drink container is made of.
enum ContainerMaterial {
  plastic('Plastic', 'plastic'),
  metal('Metal', 'can'),
  glass('Glass', 'glass'),
  other('Other', 'other');

  const ContainerMaterial(this.label, this.listLabel);

  /// Name shown on tags, e.g. "Plastic".
  final String label;

  /// Short word shown in the wallet list, e.g. "can".
  final String listLabel;
}

/// How a person describes the container. lata / embalagem / garrafa.
enum ContainerType {
  can('Can'), // lata
  carton('Carton'), // embalagem
  bottle('Bottle'); // garrafa

  const ContainerType(this.label);

  /// Shown on the form.
  final String label;
}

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
