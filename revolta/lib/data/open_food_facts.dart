import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:revolta/models/product.dart';

/// Asks Open Food Facts what [ean] is. Null when it doesn't have the product,
/// knows nothing the form asks for, or can't be reached in time. Never throws.
Future<ProductSuggestion?> lookupOpenFoodFacts(String ean) async {
  final client = HttpClient();
  try {
    return await _fetch(client, ean).timeout(const Duration(seconds: 5));
  } catch (e) {
    debugPrint('Open Food Facts lookup failed: $e');
    return null;
  } finally {
    client.close(force: true);
  }
}

Future<ProductSuggestion?> _fetch(HttpClient client, String ean) async {
  final request = await client.getUrl(
    Uri.https('world.openfoodfacts.org', '/api/v2/product/$ean', {
      'fields': 'product_name,product_name_pt,brands,quantity,packaging,packaging_tags',
    }),
  );
  // Open Food Facts asks apps to name themselves in the User-Agent.
  request.headers.set(HttpHeaders.userAgentHeader, 'Revolta/1.0');
  final response = await request.close();
  if (response.statusCode != HttpStatus.ok) return null; // 404: not in OFF
  final body = await response.transform(utf8.decoder).join();
  return parseOpenFoodFacts(jsonDecode(body) as Map<String, dynamic>);
}

/// Turns an Open Food Facts v2 product response into a suggestion. Null when
/// the product isn't there or has none of the fields the form asks for.
ProductSuggestion? parseOpenFoodFacts(Map<String, dynamic> json) {
  if (json['status'] != 1) return null;
  if (json['product'] case final Map<String, dynamic> p) {
    final name = [p['product_name_pt'], p['product_name']]
        .whereType<String>()
        .map((s) => s.trim())
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final brand = (p['brands'] as String? ?? '').split(',').first.trim();
    final withBrand = [
      name,
      if (!name.toLowerCase().contains(brand.toLowerCase())) brand,
    ].where((s) => s.isNotEmpty).join(' ');
    // The form allows 60 characters: drop the brand, then the name, rather
    // than open the form with an error or cut a name in half.
    final fullName = withBrand.length <= 60
        ? withBrand
        : name.length <= 60
        ? name
        : '';

    final size = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(ml|cl|l(?:itros?)?)\b',
      caseSensitive: false,
    ).firstMatch(p['quantity'] as String? ?? '');
    final unit = size?[2]!.toLowerCase();
    // Whole millilitres, so 33.3 cl shows as 0.333 and not 0.33299999999999996.
    final ml = size == null
        ? 0
        : (double.parse(size[1]!.replaceAll(',', '.')) *
                  (unit == 'ml' ? 1 : (unit == 'cl' ? 10 : 1000)))
              .round();
    // Only sizes the form itself accepts (a whole case of 24 L isn't one).
    final liters = ml > 0 && ml <= 20000 ? ml / 1000 : null;

    // Tags like "en:pet-1-polyethylene-terephthalate", plus the free text,
    // which can be Portuguese ("garrafa de plástico").
    final words =
        [
              ...?(p['packaging_tags'] as List?)?.whereType<String>(),
              p['packaging'] as String? ?? '',
            ]
            .join(' ')
            .toLowerCase()
            .split(RegExp(r'[^\p{L}]+', unicode: true))
            .toSet();
    bool any(List<String> keys) => keys.any(words.contains);
    final type = any(['can', 'lata'])
        ? ContainerType.can
        : any(['bottle', 'garrafa'])
        ? ContainerType.bottle
        : any(['carton', 'brick', 'tetra', 'cartão', 'cartao'])
        ? ContainerType.carton
        : null;
    // A glass bottle often lists its plastic cap too, so glass and metal win.
    final material = any(['glass', 'vidro'])
        ? ContainerMaterial.glass
        : any([
            'metal',
            'aluminium',
            'aluminum',
            'steel',
            'alumínio',
            'aluminio',
            'can',
            'lata',
          ])
        ? ContainerMaterial.metal
        : any(['plastic', 'pet', 'hdpe', 'plástico', 'plastico'])
        ? ContainerMaterial.plastic
        : null;

    if (fullName.isEmpty &&
        liters == null &&
        type == null &&
        material == null) {
      return null;
    }
    return ProductSuggestion(
      name: fullName.isEmpty ? null : fullName,
      liters: liters,
      type: type,
      material: material,
    );
  }
  return null;
}
