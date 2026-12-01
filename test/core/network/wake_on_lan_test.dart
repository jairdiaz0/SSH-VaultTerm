import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/core/network/wake_on_lan.dart';

void main() {
  group('isValidMac', () {
    test('accepts colon, dash and dotted notation', () {
      expect(isValidMac('aa:bb:cc:dd:ee:ff'), isTrue);
      expect(isValidMac('AA-BB-CC-DD-EE-FF'), isTrue);
      expect(isValidMac('aabb.ccdd.eeff'), isTrue);
      expect(isValidMac('aabbccddeeff'), isTrue);
    });

    test('rejects wrong length or non-hex characters', () {
      expect(isValidMac(''), isFalse);
      expect(isValidMac('aa:bb:cc:dd:ee'), isFalse);
      expect(isValidMac('aa:bb:cc:dd:ee:ff:00'), isFalse);
      expect(isValidMac('zz:bb:cc:dd:ee:ff'), isFalse);
    });
  });
}
