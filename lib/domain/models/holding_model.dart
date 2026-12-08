import 'package:equatable/equatable.dart';
import '../../core/money/money.dart';

class HoldingModel extends Equatable {
  final String symbol;
  final String companyName;
  final int quantity;
  final int avgPurchasePricePaise;

  const HoldingModel({
    required this.symbol,
    required this.companyName,
    required this.quantity,
    required this.avgPurchasePricePaise,
  });

  Money get avgPurchasePrice => Money.fromPaise(avgPurchasePricePaise);

  Money get investedValue => Money.fromPaise(quantity * avgPurchasePricePaise);

  Money calculateCurrentValue(Money currentLtp) {
    return Money.fromPaise(quantity * currentLtp.paise);
  }

  Money calculateProfitLoss(Money currentLtp) {
    return calculateCurrentValue(currentLtp) - investedValue;
  }

  double calculateProfitLossPercentage(Money currentLtp) {
    final invested = investedValue.paise;
    if (invested == 0) return 0.0;
    final pnl = calculateProfitLoss(currentLtp).paise;
    return (pnl / invested) * 100.0;
  }

  HoldingModel copyWith({
    String? symbol,
    String? companyName,
    int? quantity,
    int? avgPurchasePricePaise,
  }) {
    return HoldingModel(
      symbol: symbol ?? this.symbol,
      companyName: companyName ?? this.companyName,
      quantity: quantity ?? this.quantity,
      avgPurchasePricePaise: avgPurchasePricePaise ?? this.avgPurchasePricePaise,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'companyName': companyName,
      'quantity': quantity,
      'avgPurchasePricePaise': avgPurchasePricePaise,
    };
  }

  factory HoldingModel.fromJson(Map<String, dynamic> json) {
    return HoldingModel(
      symbol: json['symbol'] as String,
      companyName: json['companyName'] as String,
      quantity: json['quantity'] as int,
      avgPurchasePricePaise: json['avgPurchasePricePaise'] as int,
    );
  }

  @override
  List<Object?> get props => [symbol, companyName, quantity, avgPurchasePricePaise];
}
