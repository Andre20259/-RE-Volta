/// The key a barcode is matched on: the Catalog key and the Firestore doc id.
// Leading zeros are only padding (a UPC-A read as EAN-13, or zeros Excel
// dropped), so codes match with or without them.
String eanKey(String ean) => ean.trim().replaceFirst(RegExp(r'^0+'), '');

/// Whether [code] can be a real barcode: 12 or 13 digits with a correct
/// GTIN check digit, or any 8 digits. All zeros is never valid.
bool isValidEan(String code) {
  if (!RegExp(r'^\d+$').hasMatch(code) || eanKey(code).isEmpty) return false;
  // shortcut: 8-digit codes not checked, UPC-E's check digit needs expanding to UPC-A first; check them if 8-digit typos show up in the shared database
  if (code.length == 8) return true;
  if (code.length != 12 && code.length != 13) return false;
  // Weights 3,1,3,… from the right, check digit excluded, so leading zeros
  // don't change the sum.
  var sum = 0;
  for (var i = 0; i < code.length - 1; i++) {
    final digit = code.codeUnitAt(code.length - 2 - i) - 48;
    sum += i.isEven ? digit * 3 : digit;
  }
  return (10 - sum % 10) % 10 == code.codeUnitAt(code.length - 1) - 48;
}
