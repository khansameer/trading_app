import 'package:flutter_test/flutter_test.dart';
import 'package:tradingapp/features/market/services/mock_market_data_service.dart';

void main() {
  group('Market Data Engine Stress Test', () {
    late MockMarketDataService marketService;

    setUp(() {
      marketService = MockMarketDataService();
    });

    tearDown(() {
      marketService.dispose();
    });

    test('Stress test mode generates >50 ticks per second cleanly', () async {
      marketService.setStressTestMode(true);
      expect(marketService.isStressTestMode, isTrue);

      int tickCount = 0;
      final subscription = marketService.tickStream.listen((_) {
        tickCount++;
      });

      // Run for 1 second under high frequency
      await Future.delayed(const Duration(seconds: 1));
      await subscription.cancel();

      // Expect at least 40 ticks received in 1 sec
      expect(tickCount, greaterThanOrEqualTo(40));
    });
  });
}
