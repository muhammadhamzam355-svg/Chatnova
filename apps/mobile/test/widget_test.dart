import 'package:flutter_test/flutter_test.dart';
import 'package:chatnova/src/core/username_policy.dart';

void main() {
  group('UsernamePolicy', () {
    test('accepts lowercase letters, numbers and underscores', () {
      expect(UsernamePolicy.isValid('hamza_123'), isTrue);
    });
    test('normalizes leading @ and uppercase input', () {
      expect(UsernamePolicy.normalize(' @Hamza_7 '), 'hamza_7');
      expect(UsernamePolicy.isValid(' @Hamza_7 '), isTrue);
    });
    test('rejects names shorter than three characters', () {
      expect(UsernamePolicy.isValid('ab'), isFalse);
    });
    test('rejects names longer than twenty characters', () {
      expect(UsernamePolicy.isValid(List.filled(21, 'a').join()), isFalse);
    });
    test('rejects embedded username markers', () {
      expect(UsernamePolicy.isValid('ham@za'), isFalse);
      expect(UsernamePolicy.isValid('@@hamza'), isFalse);
    });
    test('rejects spaces and punctuation', () {
      expect(UsernamePolicy.isValid('hamza khan'), isFalse);
      expect(UsernamePolicy.isValid('hamza!'), isFalse);
    });
  });
}
