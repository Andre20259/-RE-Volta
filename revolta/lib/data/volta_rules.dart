import 'package:revolta/models/product.dart';

/// Deposit paid back for each Volta container, in cents.
const voltaDepositCents = 10;

/// Largest container Volta accepts, in litres.
const voltaMaxLiters = 3.0;

/// Whether Volta accepts containers made of [material].
bool isVoltaMaterial(ContainerMaterial material) =>
    material == ContainerMaterial.plastic ||
    material == ContainerMaterial.metal;

/// Whether a container of [liters] is small enough for Volta.
bool isVoltaSize(double liters) => liters <= voltaMaxLiters;

/// Whether [product] is a Volta container: the shop charges a deposit for it.
bool isVolta(Product product) => product.depositCents > 0;

/// Deposit of one container a person described in the app, in cents.
int describedDepositCents({
  required ContainerType type,
  required ContainerMaterial material,
  required double liters,
  required bool hasVoltaSymbol,
}) {
  // Dairy, reusable and oil packages aren't asked about: they don't carry the
  // symbol, so the symbol answer covers them.
  final volta =
      type != ContainerType.carton &&
      isVoltaMaterial(material) &&
      isVoltaSize(liters) &&
      hasVoltaSymbol;
  return volta ? voltaDepositCents : 0;
}

/// Why a product isn't covered; the screen turns it into a sentence.
enum NotVoltaReason { carton, noSymbol, general }

/// Explains why [product] isn't covered, for the "not Volta" screen.
NotVoltaReason notVoltaReason(Product product) {
  // TODO: say what failed (material or size) and which bin to use instead.
  if (product.type == ContainerType.carton) return NotVoltaReason.carton;
  if (isVoltaMaterial(product.material) &&
      isVoltaSize(product.volumeLiters) &&
      product.hasVoltaSymbol == false) {
    return NotVoltaReason.noSymbol;
  }
  return NotVoltaReason.general;
}
