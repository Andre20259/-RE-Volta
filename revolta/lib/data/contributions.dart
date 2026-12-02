import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:revolta/data/ean.dart';
import 'package:revolta/models/product.dart';

/// Products people added, shared with every phone.
abstract interface class Contributions {
  /// Null when nobody added it, or offline and not cached. Never throws.
  Future<Product?> lookup(String ean);

  /// Saves for everyone; returns at once (queued). Never overwrites an
  /// existing barcode. Never throws: failures are logged.
  void add(Product product);
}

/// Keeps added products in memory: the fallback before Firebase is set up,
/// and the fake in tests.
class MemoryContributions implements Contributions {
  MemoryContributions();

  final _products = <String, Product>{};

  @override
  Future<Product?> lookup(String ean) async => _products[eanKey(ean)];

  // First write wins, like the Firestore rules.
  @override
  void add(Product product) =>
      _products.putIfAbsent(eanKey(product.ean), () => product);
}

/// Shared products in Cloud Firestore, `products/{eanKey}`. Its offline cache
/// serves reads and queues writes, so there is no sync code here.
class _FirestoreContributions implements Contributions {
  final _products = FirebaseFirestore.instance.collection('products');

  @override
  Future<Product?> lookup(String ean) async {
    try {
      final data = (await _products.doc(eanKey(ean)).get()).data();
      return data == null ? null : Product.fromJson(data);
    } catch (e) {
      debugPrint('Shared products: lookup of $ean failed: $e');
      return null;
    }
  }

  @override
  void add(Product product) {
    try {
      // Not awaited: set() only completes on the server's ack, offline that's
      // never. The write is queued and sent when online.
      unawaited(
        _products
            .doc(eanKey(product.ean))
            .set({
              ...product.toJson(),
              'createdAt': FieldValue.serverTimestamp(),
            })
            .catchError((Object e) {
              // E.g. another phone added this barcode first (rules: create only).
              debugPrint('Shared products: saving ${product.ean} failed: $e');
            }),
      );
    } catch (e) {
      debugPrint('Shared products: saving ${product.ean} failed: $e');
    }
  }
}

/// Firestore if Firebase is configured, else [MemoryContributions].
Future<Contributions> openContributions() async {
  try {
    // No options: reads google-services.json / GoogleService-Info.plist.
    await Firebase.initializeApp();
    return _FirestoreContributions();
  } catch (e) {
    debugPrint('Shared products off (Firebase not set up): $e');
    return MemoryContributions();
  }
}
