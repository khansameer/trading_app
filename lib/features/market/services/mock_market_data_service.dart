import 'dart:async';
import 'dart:math';
import '../../../core/money/money.dart';
import '../../../domain/models/stock_model.dart';

class PriceTickEvent {
  final String symbol;
  final Money previousPrice;
  final Money newPrice;
  final Money priceDifference;
  final double percentageDifference;
  final DateTime timestamp;
  final PriceDirection direction;

  const PriceTickEvent({
    required this.symbol,
    required this.previousPrice,
    required this.newPrice,
    required this.priceDifference,
    required this.percentageDifference,
    required this.timestamp,
    required this.direction,
  });
}

class MockMarketDataService {
  final Map<String, StockModel> _stocksMap = {};
  final StreamController<Map<String, StockModel>> _marketStreamController =
      StreamController<Map<String, StockModel>>.broadcast();
  final StreamController<PriceTickEvent> _tickStreamController =
      StreamController<PriceTickEvent>.broadcast();

  Timer? _timer;
  final Random _random = Random();
  bool _isStressTestMode = false;

  MockMarketDataService() {
    _initializeStocks();
    startFeed();
  }

  void _initializeStocks() {
    for (final stock in StockModel.initialStocks) {
      _stocksMap[stock.symbol] = stock;
    }
  }

  Map<String, StockModel> get currentStocks => Map.unmodifiable(_stocksMap);

  StockModel? getStock(String symbol) => _stocksMap[symbol];

  Stream<Map<String, StockModel>> get marketStream => _marketStreamController.stream;
  Stream<PriceTickEvent> get tickStream => _tickStreamController.stream;

  bool get isStressTestMode => _isStressTestMode;

  void setStressTestMode(bool enable) {
    if (_isStressTestMode == enable) return;
    _isStressTestMode = enable;
    startFeed();
  }

  void startFeed() {
    _timer?.cancel();

    // Normal mode: ~10 ticks per second total (1 tick per second per stock on average)
    // Stress mode: ~60 ticks per second total (>50 ticks/sec requirement)
    final intervalMs = _isStressTestMode ? 16 : 100;

    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      _generateNextTick();
    });
  }

  void stopFeed() {
    _timer?.cancel();
    _timer = null;
  }

  void _generateNextTick() {
    if (_stocksMap.isEmpty) return;

    // Pick a stock to tick
    final symbols = _stocksMap.keys.toList();
    final targetSymbol = symbols[_random.nextInt(symbols.length)];
    final currentStock = _stocksMap[targetSymbol]!;

    // Generate price change: -0.8% to +0.8%
    final percentDelta = (_random.nextDouble() * 1.6 - 0.8) / 100.0;
    final currentPaise = currentStock.lastTradedPrice.paise;
    int deltaPaise = (currentPaise * percentDelta).round();

    // Ensure at least 10 paise change if non-zero
    if (deltaPaise == 0) {
      deltaPaise = _random.nextBool() ? 10 : -10;
    }

    final newPaise = max(100, currentPaise + deltaPaise); // Floor at ₹1.00
    final newPrice = Money.fromPaise(newPaise);
    final prevPrice = currentStock.lastTradedPrice;

    final PriceDirection direction = newPrice > prevPrice
        ? PriceDirection.up
        : newPrice < prevPrice
            ? PriceDirection.down
            : PriceDirection.unchanged;

    final updatedStock = currentStock.copyWith(
      lastTradedPrice: newPrice,
      lastDirection: direction,
      lastUpdated: DateTime.now(),
    );

    _stocksMap[targetSymbol] = updatedStock;

    final tickEvent = PriceTickEvent(
      symbol: targetSymbol,
      previousPrice: prevPrice,
      newPrice: newPrice,
      priceDifference: newPrice - prevPrice,
      percentageDifference: prevPrice.paise == 0
          ? 0.0
          : ((newPrice.paise - prevPrice.paise) / prevPrice.paise) * 100.0,
      timestamp: DateTime.now(),
      direction: direction,
    );

    if (!_marketStreamController.isClosed) {
      _marketStreamController.add(Map.from(_stocksMap));
    }
    if (!_tickStreamController.isClosed) {
      _tickStreamController.add(tickEvent);
    }
  }

  void dispose() {
    stopFeed();
    _marketStreamController.close();
    _tickStreamController.close();
  }
}
