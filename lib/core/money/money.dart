import 'package:intl/intl.dart';

/// Immutable financial value object using integer paise to prevent floating point drift.
/// 1 Rupee = 100 Paise.
class Money implements Comparable<Money> {
  final int paise;

  const Money.fromPaise(this.paise);

  factory Money.fromRupees(double rupees) {
    return Money.fromPaise((rupees * 100).round());
  }

  factory Money.zero() => const Money.fromPaise(0);

  double get toRupees => paise / 100.0;

  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;
  bool get isZero => paise == 0;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator *(num multiplier) => Money.fromPaise((paise * multiplier).round());
  Money operator /(num divisor) => Money.fromPaise((paise / divisor).round());

  bool operator >(Money other) => paise > other.paise;
  bool operator <(Money other) => paise < other.paise;
  bool operator >=(Money other) => paise >= other.paise;
  bool operator <=(Money other) => paise <= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Money && runtimeType == other.runtimeType && paise == other.paise;

  @override
  int get hashCode => paise.hashCode;

  /// Formats currency in Indian Rupee standard: ₹1,00,000.00
  String get formatted {
    final formatter = NumberFormat.currency(
      symbol: '₹',
      decimalDigits: 2,
      locale: 'en_IN',
    );
    return formatter.format(toRupees);
  }

  /// Formats price change with sign (+₹12.50 or -₹5.20)
  String get formattedWithSign {
    final prefix = isPositive ? '+' : '';
    return '$prefix$formatted';
  }

  @override
  String toString() => formatted;
}
