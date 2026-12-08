import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/money/money.dart';
import '../data/local_storage/hive_storage_service.dart';
import '../domain/models/stock_model.dart';
import '../domain/models/watchlist_model.dart';
import '../domain/models/holding_model.dart';
import '../domain/models/order_model.dart';
import '../features/market/services/mock_market_data_service.dart';

// --- Hive Storage Provider ---
final hiveStorageProvider = Provider<HiveStorageService>((ref) {
  throw UnimplementedError('Initialize hiveStorageProvider in ProviderScope overrides');
});

// --- Market Data Service & Streams ---
final marketDataServiceProvider = Provider<MockMarketDataService>((ref) {
  final service = MockMarketDataService();
  ref.onDispose(() => service.dispose());
  return service;
});

final allStocksStreamProvider = StreamProvider<Map<String, StockModel>>((ref) {
  final service = ref.watch(marketDataServiceProvider);
  return service.marketStream;
});

final stockProvider = Provider.family<StockModel?, String>((ref, symbol) {
  final asyncStocks = ref.watch(allStocksStreamProvider);
  final service = ref.watch(marketDataServiceProvider);
  return asyncStocks.maybeWhen(
    data: (stocksMap) => stocksMap[symbol] ?? service.getStock(symbol),
    orElse: () => service.getStock(symbol),
  );
});

// --- Stress Test Mode Notifier ---
final isStressTestProvider = NotifierProvider<StressTestNotifier, bool>(StressTestNotifier.new);

class StressTestNotifier extends Notifier<bool> {
  @override
  bool build() {
    final marketService = ref.watch(marketDataServiceProvider);
    return marketService.isStressTestMode;
  }

  void toggle() {
    state = !state;
    ref.read(marketDataServiceProvider).setStressTestMode(state);
  }
}

// --- Theme Mode Notifier ---
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void toggleTheme() {
    if (state == ThemeMode.light) {
      state = ThemeMode.dark;
    } else {
      state = ThemeMode.light;
    }
  }

  void setTheme(ThemeMode mode) {
    state = mode;
  }
}

// --- Watchlists Notifier ---
final watchlistsProvider = NotifierProvider<WatchlistsNotifier, List<WatchlistModel>>(WatchlistsNotifier.new);

class WatchlistsNotifier extends Notifier<List<WatchlistModel>> {
  @override
  List<WatchlistModel> build() {
    final storage = ref.watch(hiveStorageProvider);
    return storage.getWatchlists();
  }

  void reload() {
    final storage = ref.read(hiveStorageProvider);
    state = storage.getWatchlists();
  }

  Future<void> createWatchlist(String name) async {
    final storage = ref.read(hiveStorageProvider);
    final id = 'w_${DateTime.now().millisecondsSinceEpoch}';
    final newWatchlist = WatchlistModel(id: id, name: name, symbols: const []);
    await storage.saveWatchlist(newWatchlist);
    state = storage.getWatchlists();
  }

  Future<void> renameWatchlist(String id, String newName) async {
    final storage = ref.read(hiveStorageProvider);
    final index = state.indexWhere((w) => w.id == id);
    if (index == -1) return;
    final updated = state[index].copyWith(name: newName);
    await storage.saveWatchlist(updated);
    state = storage.getWatchlists();
  }

  Future<void> deleteWatchlist(String id) async {
    final storage = ref.read(hiveStorageProvider);
    await storage.deleteWatchlist(id);
    state = storage.getWatchlists();
  }

  Future<bool> addStockToWatchlist(String watchlistId, String symbol) async {
    final storage = ref.read(hiveStorageProvider);
    final index = state.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return false;

    final watchlist = state[index];
    if (watchlist.symbols.contains(symbol)) {
      return false; // Prevent duplicate stock in same watchlist
    }

    final updatedSymbols = List<String>.from(watchlist.symbols)..add(symbol);
    final updated = watchlist.copyWith(symbols: updatedSymbols);
    await storage.saveWatchlist(updated);
    state = storage.getWatchlists();
    return true;
  }

  Future<void> removeStockFromWatchlist(String watchlistId, String symbol) async {
    final storage = ref.read(hiveStorageProvider);
    final index = state.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;

    final watchlist = state[index];
    final updatedSymbols = List<String>.from(watchlist.symbols)..remove(symbol);
    final updated = watchlist.copyWith(symbols: updatedSymbols);
    await storage.saveWatchlist(updated);
    state = storage.getWatchlists();
  }

  Future<void> reorderStocks(String watchlistId, int oldIndex, int newIndex) async {
    final storage = ref.read(hiveStorageProvider);
    final index = state.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;

    final watchlist = state[index];
    final symbols = List<String>.from(watchlist.symbols);

    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final String item = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, item);

    final updated = watchlist.copyWith(symbols: symbols);
    await storage.saveWatchlist(updated);
    state = storage.getWatchlists();
  }
}

// Active Watchlist ID Notifier
final activeWatchlistIdProvider = NotifierProvider<ActiveWatchlistIdNotifier, String?>(ActiveWatchlistIdNotifier.new);

class ActiveWatchlistIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    final watchlists = ref.watch(watchlistsProvider);
    return watchlists.isNotEmpty ? watchlists.first.id : null;
  }

  void setActiveId(String? id) {
    state = id;
  }
}

// --- Holdings Notifier ---
final holdingsProvider = NotifierProvider<HoldingsNotifier, List<HoldingModel>>(HoldingsNotifier.new);

class HoldingsNotifier extends Notifier<List<HoldingModel>> {
  @override
  List<HoldingModel> build() {
    final storage = ref.watch(hiveStorageProvider);
    return storage.getHoldings();
  }

  void reload() {
    final storage = ref.read(hiveStorageProvider);
    state = storage.getHoldings();
  }

  Future<void> updateHoldingOnBuy({
    required String symbol,
    required String companyName,
    required int buyQty,
    required Money buyPrice,
  }) async {
    final storage = ref.read(hiveStorageProvider);
    final existingIndex = state.indexWhere((h) => h.symbol == symbol);
    if (existingIndex == -1) {
      final newHolding = HoldingModel(
        symbol: symbol,
        companyName: companyName,
        quantity: buyQty,
        avgPurchasePricePaise: buyPrice.paise,
      );
      await storage.saveHolding(newHolding);
    } else {
      final existing = state[existingIndex];
      final totalQty = existing.quantity + buyQty;
      final totalCostPaise = existing.investedValue.paise + (buyQty * buyPrice.paise);
      final newAvgPaise = (totalCostPaise / totalQty).round();

      final updatedHolding = existing.copyWith(
        quantity: totalQty,
        avgPurchasePricePaise: newAvgPaise,
      );
      await storage.saveHolding(updatedHolding);
    }
    state = storage.getHoldings();
  }

  Future<bool> updateHoldingOnSell({
    required String symbol,
    required int sellQty,
  }) async {
    final storage = ref.read(hiveStorageProvider);
    final existingIndex = state.indexWhere((h) => h.symbol == symbol);
    if (existingIndex == -1) return false;

    final existing = state[existingIndex];
    if (sellQty > existing.quantity) return false;

    final remainingQty = existing.quantity - sellQty;
    if (remainingQty <= 0) {
      await storage.deleteHolding(symbol);
    } else {
      final updatedHolding = existing.copyWith(quantity: remainingQty);
      await storage.saveHolding(updatedHolding);
    }
    state = storage.getHoldings();
    return true;
  }
}

// --- Orders Notifier ---
final ordersProvider = NotifierProvider<OrdersNotifier, List<OrderModel>>(OrdersNotifier.new);

class OrdersNotifier extends Notifier<List<OrderModel>> {
  @override
  List<OrderModel> build() {
    final storage = ref.watch(hiveStorageProvider);
    return storage.getOrders();
  }

  void reload() {
    final storage = ref.read(hiveStorageProvider);
    state = storage.getOrders();
  }

  Future<void> addOrder(OrderModel order) async {
    final storage = ref.read(hiveStorageProvider);
    await storage.saveOrder(order);
    state = storage.getOrders();
  }
}

// --- Wallet Notifier ---
final walletProvider = NotifierProvider<WalletNotifier, Money>(WalletNotifier.new);

class WalletNotifier extends Notifier<Money> {
  @override
  Money build() {
    final storage = ref.watch(hiveStorageProvider);
    return Money.fromPaise(storage.getWalletBalancePaise());
  }

  void reload() {
    final storage = ref.read(hiveStorageProvider);
    state = Money.fromPaise(storage.getWalletBalancePaise());
  }

  Future<bool> deductBalance(Money amount) async {
    final storage = ref.read(hiveStorageProvider);
    if (amount > state) return false;
    final newBalance = state - amount;
    await storage.saveWalletBalancePaise(newBalance.paise);
    state = newBalance;
    return true;
  }

  Future<void> addBalance(Money amount) async {
    final storage = ref.read(hiveStorageProvider);
    final newBalance = state + amount;
    await storage.saveWalletBalancePaise(newBalance.paise);
    state = newBalance;
  }
}
