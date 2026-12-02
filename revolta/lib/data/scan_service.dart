import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/ean.dart';
import 'package:revolta/data/volta_rules.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/state/wallet.dart';

/// Turns a barcode into a result and credits the wallet when it's Volta.
class ScanService {
  ScanService({
    required this.catalog,
    required this.contributions,
    required this.wallet,
  });

  final Catalog catalog;
  final Contributions contributions;
  final Wallet wallet;

  /// Handles one barcode, read by the camera or typed by the user.
  Future<ScanResult> submit(String ean) async {
    // Bad check digits never reach the shared database.
    final product =
        await catalog.lookup(ean) ??
        (isValidEan(ean) ? await contributions.lookup(ean) : null);
    if (product == null) return UnknownProductResult(ean);
    return _credit(product);
  }

  /// Saves a product the person described for everyone, then handles it
  /// like a scanned one.
  ScanResult addProduct({
    required String ean,
    required String name,
    required double liters,
    required ContainerType type,
    required ContainerMaterial material,
    required bool hasVoltaSymbol,
  }) {
    final product = Product(
      ean: ean,
      name: name.trim(),
      material: material,
      volumeLiters: liters,
      depositCents: describedDepositCents(
        type: type,
        material: material,
        liters: liters,
        hasVoltaSymbol: hasVoltaSymbol,
      ),
      type: type,
      hasVoltaSymbol: hasVoltaSymbol,
    );
    contributions.add(product);
    return _credit(product);
  }

  ScanResult _credit(Product product) {
    if (!isVolta(product)) return NotVoltaResult(product);

    final scan = Scan(
      product: product,
      scannedAt: DateTime.now(),
      depositCents: product.depositCents,
    );
    wallet.add(scan);
    return VoltaResult(scan);
  }
}
