import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:revolta/data/ean.dart';
import 'package:revolta/models/product.dart';

/// Finds the product behind a barcode, in the bundled assets/products.json
/// (El Corte Inglés drinks, with the deposit each one is sold with).
class Catalog {
  late final Future<Map<String, Product>> _products = _load();

  /// Returns the product with this [ean], or null if it isn't known.
  Future<Product?> lookup(String ean) async => (await _products)[eanKey(ean)];

  static Future<Map<String, Product>> _load() async {
    // load + utf8.decode instead of loadString: for files over 50 KB loadString
    // decodes in a separate isolate, which never finishes inside widget tests.
    final bytes = await rootBundle.load('assets/products.json');
    final rows = jsonDecode(utf8.decode(bytes.buffer.asUint8List())) as List;
    return {
      for (final row in rows.cast<Map<String, dynamic>>())
        eanKey(row['ean'] as String): Product.fromJson(row),
    };
  }
}
