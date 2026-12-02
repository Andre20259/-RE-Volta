import 'package:revolta/models/product.dart';

/// One container the user scanned into the wallet.
class Scan {
  const Scan({
    required this.product,
    required this.scannedAt,
    required this.depositCents,
  });

  final Product product;
  final DateTime scannedAt;

  /// Deposit this container is worth, in cents.
  final int depositCents;

  factory Scan.fromJson(Map<String, dynamic> json) => Scan(
    product: Product.fromJson(json['product'] as Map<String, dynamic>),
    scannedAt: DateTime.parse(json['scannedAt'] as String),
    depositCents: json['depositCents'] as int,
  );

  Map<String, dynamic> toJson() => {
    'product': product.toJson(),
    'scannedAt': scannedAt.toIso8601String(),
    'depositCents': depositCents,
  };
}
