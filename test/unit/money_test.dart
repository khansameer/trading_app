import 'package:flutter_test/flutter_test.dart';
import 'package:tradingapp/core/money/money.dart';

void main() {
  group('Money Value Object Tests', () {
    test('Correctly converts rupees to paise and back', () {
      final money = Money.fromRupees(1234.56);
      expect(money.paise, equals(123456));
      expect(money.toRupees, equals(1234.56));
    });

    test('Formatted string follows Indian Rupee format', () {
      final money = Money.fromRupees(100000.00);
      expect(money.formatted, contains('₹1,00,000.00'));
    });

    test('Formatted string with sign works for positive and negative values', () {
      final pos = Money.fromRupees(50.25);
      final neg = Money.fromRupees(-50.25);

      expect(pos.formattedWithSign, contains('+₹50.25'));
      expect(neg.formattedWithSign, contains('-₹50.25'));
    });

    test('Money arithmetic prevents floating point drift', () {
      final a = Money.fromRupees(10.10);
      final b = Money.fromRupees(20.20);
      final sum = a + b;

      expect(sum.paise, equals(3030));
      expect(sum.toRupees, equals(30.30));
    });

    test('Money comparison operators work correctly', () {
      final m1 = Money.fromRupees(100);
      final m2 = Money.fromRupees(200);

      expect(m2 > m1, isTrue);
      expect(m1 < m2, isTrue);
      expect(m1 == Money.fromRupees(100), isTrue);
    });
  });
}
