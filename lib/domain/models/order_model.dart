import 'package:equatable/equatable.dart';
import '../../core/money/money.dart';

enum OrderSide { buy, sell }

class OrderModel extends Equatable {
  final String id;
  final String symbol;
  final String companyName;
  final OrderSide side;
  final int quantity;
  final int executionPricePaise;
  final int totalAmountPaise;
  final DateTime timestamp;
  final String status;

  const OrderModel({
    required this.id,
    required this.symbol,
    required this.companyName,
    required this.side,
    required this.quantity,
    required this.executionPricePaise,
    required this.totalAmountPaise,
    required this.timestamp,
    this.status = 'EXECUTED',
  });

  Money get executionPrice => Money.fromPaise(executionPricePaise);
  Money get totalAmount => Money.fromPaise(totalAmountPaise);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'symbol': symbol,
      'companyName': companyName,
      'side': side.name,
      'quantity': quantity,
      'executionPricePaise': executionPricePaise,
      'totalAmountPaise': totalAmountPaise,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
    };
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      companyName: json['companyName'] as String,
      side: json['side'] == 'buy' ? OrderSide.buy : OrderSide.sell,
      quantity: json['quantity'] as int,
      executionPricePaise: json['executionPricePaise'] as int,
      totalAmountPaise: json['totalAmountPaise'] as int,
      timestamp: DateTime.parse(json['timestamp'] as String),
      status: json['status'] as String? ?? 'EXECUTED',
    );
  }

  @override
  List<Object?> get props => [
        id,
        symbol,
        companyName,
        side,
        quantity,
        executionPricePaise,
        totalAmountPaise,
        timestamp,
        status,
      ];
}
