import 'package:flutter_test/flutter_test.dart';
import 'package:ssh_vault_term/features/server_apps/domain/human_size.dart';

void main() {
  group('parseHumanSize', () {
    test('parses docker decimal units', () {
      expect(parseHumanSize('1kB'), 1000);
      expect(parseHumanSize('1MB'), 1000000);
      expect(parseHumanSize('1.5GB'), 1500000000);
      expect(parseHumanSize('0B'), 0);
    });

    test('parses binary units when suffixed', () {
      expect(parseHumanSize('1KiB'), 1024);
      expect(parseHumanSize('2MiB'), 2 * 1024 * 1024);
    });

    test('accepts a decimal comma and surrounding space', () {
      expect(parseHumanSize(' 1,5 GB '), 1500000000);
    });

    test('returns null for unparseable input', () {
      expect(parseHumanSize(''), isNull);
      expect(parseHumanSize('abc'), isNull);
      expect(parseHumanSize('12x'), isNull);
    });
  });
}
