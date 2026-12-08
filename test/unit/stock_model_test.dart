import 'package:flutter_test/flutter_test.dart';
import 'package:tradingapp/core/money/money.dart';
import 'package:tradingapp/domain/models/stock_model.dart';

void main() {
  group('StockModel Tests', () {
    test('Initial stocks list contains exactly 10 master stocks', () {
      final stocks = StockModel.initialStocks;
      expect(stocks.length, equals(10));

      final symbols = stocks.map((s) => s.symbol).toList();
      expect(
        symbols,
        containsAll([
          'RELIANCE',
          'TCS',
          'INFY',
          'HDFCBANK',
          'ICICIBANK',
          'SBIN',
          'ITC',
          'LT',
          'BHARTIARTL',
          'AXISBANK',
        ]),
      );
    });

    test('Calculates price change and percentage change accurately', () {
      final stock = StockModel(
        symbol: 'TEST',
        name: 'Test Inc',
        startingPrice: Money.fromRupees(100.00),
        lastTradedPrice: Money.fromRupees(110.00),
        previousClose: Money.fromRupees(100.00),
        lastUpdated: DateTime.now(),
      );

      expect(stock.priceChange, equals(Money.fromRupees(10.00)));
      expect(stock.percentageChange, equals(10.0));
      expect(stock.isBullish, isTrue);
    });
  });
}
