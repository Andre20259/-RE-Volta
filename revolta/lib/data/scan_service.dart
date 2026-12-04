import 'package:revolta/data/catalog.dart';
import 'package:revolta/data/contributions.dart';
import 'package:revolta/data/ean.dart';
import 'package:revolta/data/open_food_facts.dart';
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
    this.suggest = lookupOpenFoodFacts,
  });

  final Catalog catalog;
  final Contributions contributions;
  final Wallet wallet;

  /// Asks Open Food Facts about an unknown barcode, to pre-fill the form.
  final Future<ProductSuggestion?> Function(String ean) suggest;

  /// Handles one barcode, read by the camera or typed by the user.
  Future<ScanResult> submit(String ean) async {
    // The shared database has every product; the bundled file answers when
    // it can't be reached. Bad check digits never reach the database.
    final product =
        (isValidEan(ean) ? await contributions.lookup(ean) : null) ??
        await catalog.lookup(ean);
    if (product != null) return _credit(product);
    // Only codes the form will ask about; a bad check digit isn't looked up.
    return UnknownProductResult(
      ean,
      isValidEan(ean) ? await suggest(ean) : null,
    );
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
