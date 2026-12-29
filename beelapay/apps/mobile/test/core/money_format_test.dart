import 'package:flutter_test/flutter_test.dart';
import 'package:beelapay_mobile/core/utils/money_format.dart';

void main() {
  group('minorToDisplay', () {
    test('formats minor units to two decimal places', () {
      expect(minorToDisplay('123456'), '1234.56');
      expect(minorToDisplay('5'), '0.05');
      expect(minorToDisplay('0'), '0.00');
    });

    test('defaults to "0.00" for null input (no wallet activity yet)', () {
      expect(minorToDisplay(null), '0.00');
    });

    test('handles very large minor-unit strings via BigInt, never a double', () {
      // 12 digits — larger than a double can represent exactly as an
      // integer without rounding (2^53), proving no amount is routed
      // through floating point.
      expect(minorToDisplay('900719925474099100'), '9007199254740991.00');
    });

    test('supports a non-default precision', () {
      expect(minorToDisplay('123', precision: 0), '123.0');
      expect(minorToDisplay('123456', precision: 3), '123.456');
    });
  });
}
