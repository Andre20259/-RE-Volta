import 'package:flutter_test/flutter_test.dart';

import 'package:revolta/data/ean.dart';

void main() {
  test('EAN-13 check digit', () {
    expect(isValidEan('5601163108715'), isTrue);
    expect(isValidEan('5601163108716'), isFalse);
    expect(isValidEan('1234567890123'), isFalse);
  });

  test('UPC-A check digit', () {
    expect(isValidEan('036000291452'), isTrue);
    expect(isValidEan('036000291453'), isFalse);
  });

  test('a padded UPC-A is still valid', () {
    expect(isValidEan('0036000291452'), isTrue);
  });

  test('any 8 digits pass', () {
    expect(isValidEan('96385074'), isTrue);
  });

  test('wrong lengths, letters and all zeros are invalid', () {
    for (final code in [
      '1234567',
      '12345678901234',
      '',
      '560116310871A',
      '0000000000000',
      '00000000',
    ]) {
      expect(isValidEan(code), isFalse, reason: code);
    }
  });

  test('eanKey trims and drops leading zeros', () {
    expect(eanKey(' 0031200041043 '), '31200041043');
  });
}
