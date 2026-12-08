import '../../core/money/money.dart';

enum PriceDirection { up, down, unchanged }

class StockModel {
  final String symbol;
  final String name;
  final Money startingPrice;
  final Money lastTradedPrice;
  final Money previousClose;
  final DateTime lastUpdated;
  final PriceDirection lastDirection;

  const StockModel({
    required this.symbol,
    required this.name,
    required this.startingPrice,
    required this.lastTradedPrice,
    required this.previousClose,
    required this.lastUpdated,
    this.lastDirection = PriceDirection.unchanged,
  });

  Money get priceChange => lastTradedPrice - previousClose;

  double get percentageChange {
    if (previousClose.paise == 0) return 0.0;
    return ((lastTradedPrice.paise - previousClose.paise) / previousClose.paise) * 100.0;
  }

  bool get isBullish => priceChange.paise >= 0;

  StockModel copyWith({
    Money? lastTradedPrice,
    PriceDirection? lastDirection,
    DateTime? lastUpdated,
  }) {
    return StockModel(
      symbol: symbol,
      name: name,
      startingPrice: startingPrice,
      lastTradedPrice: lastTradedPrice ?? this.lastTradedPrice,
      previousClose: previousClose,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      lastDirection: lastDirection ?? this.lastDirection,
    );
  }

  /// Initial master data of 10 mandatory stocks
  static List<StockModel> get initialStocks {
    final now = DateTime.now();
    return [
      StockModel(
        symbol: 'RELIANCE',
        name: 'Reliance Industries Ltd.',
        startingPrice: Money.fromRupees(2450.00),
        lastTradedPrice: Money.fromRupees(2450.00),
        previousClose: Money.fromRupees(2430.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'TCS',
        name: 'Tata Consultancy Services Ltd.',
        startingPrice: Money.fromRupees(3850.00),
        lastTradedPrice: Money.fromRupees(3850.00),
        previousClose: Money.fromRupees(3820.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'INFY',
        name: 'Infosys Limited',
        startingPrice: Money.fromRupees(1520.00),
        lastTradedPrice: Money.fromRupees(1520.00),
        previousClose: Money.fromRupees(1535.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'HDFCBANK',
        name: 'HDFC Bank Limited',
        startingPrice: Money.fromRupees(1440.00),
        lastTradedPrice: Money.fromRupees(1440.00),
        previousClose: Money.fromRupees(1432.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'ICICIBANK',
        name: 'ICICI Bank Limited',
        startingPrice: Money.fromRupees(1080.00),
        lastTradedPrice: Money.fromRupees(1080.00),
        previousClose: Money.fromRupees(1075.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'SBIN',
        name: 'State Bank of India',
        startingPrice: Money.fromRupees(750.00),
        lastTradedPrice: Money.fromRupees(750.00),
        previousClose: Money.fromRupees(742.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'ITC',
        name: 'ITC Limited',
        startingPrice: Money.fromRupees(430.00),
        lastTradedPrice: Money.fromRupees(430.00),
        previousClose: Money.fromRupees(428.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'LT',
        name: 'Larsen & Toubro Ltd.',
        startingPrice: Money.fromRupees(3600.00),
        lastTradedPrice: Money.fromRupees(3600.00),
        previousClose: Money.fromRupees(3580.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'BHARTIARTL',
        name: 'Bharti Airtel Limited',
        startingPrice: Money.fromRupees(1210.00),
        lastTradedPrice: Money.fromRupees(1210.00),
        previousClose: Money.fromRupees(1205.00),
        lastUpdated: now,
      ),
      StockModel(
        symbol: 'AXISBANK',
        name: 'Axis Bank Limited',
        startingPrice: Money.fromRupees(1120.00),
        lastTradedPrice: Money.fromRupees(1120.00),
        previousClose: Money.fromRupees(1130.00),
        lastUpdated: now,
      ),
    ];
  }
}
