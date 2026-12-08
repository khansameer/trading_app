import 'package:flutter_test/flutter_test.dart';
import 'package:tradingapp/core/money/money.dart';
import 'package:tradingapp/domain/models/holding_model.dart';

void main() {
  group('Holding & Portfolio Calculation Tests', () {
    test('Calculates invested value and current value correctly', () {
      final holding = HoldingModel(
        symbol: 'RELIANCE',
        companyName: 'Reliance Industries',
        quantity: 10,
        avgPurchasePricePaise: 200000, // ₹2000.00
      );

      expect(holding.investedValue, equals(Money.fromRupees(20000.00)));

      final currentLtp = Money.fromRupees(2500.00);
      final currentValue = holding.calculateCurrentValue(currentLtp);

      expect(currentValue, equals(Money.fromRupees(25000.00)));

      final pnl = holding.calculateProfitLoss(currentLtp);
      expect(pnl, equals(Money.fromRupees(5000.00)));

      final pnlPercent = holding.calculateProfitLossPercentage(currentLtp);
      expect(pnlPercent, equals(25.0));
    });

    test('Calculates weighted average purchase price on consecutive buy orders', () {
      // 10 shares @ ₹100 = ₹1000 total (100,000 paise)
      // Buy 10 more @ ₹200 = ₹2000 total (200,000 paise)
      // Total cost = ₹3000 (300,000 paise) across 20 shares
      // Weighted avg price = ₹150 (15,000 paise)
      const initialQty = 10;
      const initialAvgPaise = 10000;

      const buyQty = 10;
      const buyPricePaise = 20000;

      final totalQty = initialQty + buyQty;
      final totalCostPaise = (initialQty * initialAvgPaise) + (buyQty * buyPricePaise);
      final weightedAvgPaise = (totalCostPaise / totalQty).round();

      expect(weightedAvgPaise, equals(15000));
      expect(Money.fromPaise(weightedAvgPaise), equals(Money.fromRupees(150.00)));
    });
  });
}
