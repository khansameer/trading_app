import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/models/watchlist_model.dart';
import '../../domain/models/holding_model.dart';
import '../../domain/models/order_model.dart';

class HiveStorageService {
  static const String watchlistsBoxName = 'watchlists_box';
  static const String holdingsBoxName = 'holdings_box';
  static const String ordersBoxName = 'orders_box';
  static const String walletBoxName = 'wallet_box';

  static const int initialWalletPaise = 10000000; // ₹1,00,000.00 in paise

  late Box<String> _watchlistsBox;
  late Box<String> _holdingsBox;
  late Box<String> _ordersBox;
  late Box<int> _walletBox;

  Future<void> init() async {
    await Hive.initFlutter();

    _watchlistsBox = await Hive.openBox<String>(watchlistsBoxName);
    _holdingsBox = await Hive.openBox<String>(holdingsBoxName);
    _ordersBox = await Hive.openBox<String>(ordersBoxName);
    _walletBox = await Hive.openBox<int>(walletBoxName);

    await _seedDefaultsIfEmpty();
  }

  Future<void> _seedDefaultsIfEmpty() async {
    // Seed Wallet if empty
    if (!_walletBox.containsKey('balance_paise')) {
      await _walletBox.put('balance_paise', initialWalletPaise);
    }

    // Seed Watchlists if empty
    if (_watchlistsBox.isEmpty) {
      final defaultWatchlists = [
        const WatchlistModel(
          id: 'w_main',
          name: 'Main Watchlist',
          symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'SBIN'],
        ),
        const WatchlistModel(
          id: 'w_banking',
          name: 'Banking & Financials',
          symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
      ];

      for (final w in defaultWatchlists) {
        await saveWatchlist(w);
      }
    }
  }

  // --- Watchlists ---
  List<WatchlistModel> getWatchlists() {
    return _watchlistsBox.values.map((e) {
      final json = jsonDecode(e) as Map<String, dynamic>;
      return WatchlistModel.fromJson(json);
    }).toList();
  }

  Future<void> saveWatchlist(WatchlistModel watchlist) async {
    final jsonStr = jsonEncode(watchlist.toJson());
    await _watchlistsBox.put(watchlist.id, jsonStr);
  }

  Future<void> deleteWatchlist(String id) async {
    await _watchlistsBox.delete(id);
  }

  // --- Holdings ---
  List<HoldingModel> getHoldings() {
    return _holdingsBox.values.map((e) {
      final json = jsonDecode(e) as Map<String, dynamic>;
      return HoldingModel.fromJson(json);
    }).toList();
  }

  Future<void> saveHolding(HoldingModel holding) async {
    if (holding.quantity <= 0) {
      await _holdingsBox.delete(holding.symbol);
    } else {
      final jsonStr = jsonEncode(holding.toJson());
      await _holdingsBox.put(holding.symbol, jsonStr);
    }
  }

  Future<void> deleteHolding(String symbol) async {
    await _holdingsBox.delete(symbol);
  }

  // --- Orders ---
  List<OrderModel> getOrders() {
    final list = _ordersBox.values.map((e) {
      final json = jsonDecode(e) as Map<String, dynamic>;
      return OrderModel.fromJson(json);
    }).toList();

    // Sort latest first
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  Future<void> saveOrder(OrderModel order) async {
    final jsonStr = jsonEncode(order.toJson());
    await _ordersBox.put(order.id, jsonStr);
  }

  // --- Wallet ---
  int getWalletBalancePaise() {
    return _walletBox.get('balance_paise', defaultValue: initialWalletPaise)!;
  }

  Future<void> saveWalletBalancePaise(int balancePaise) async {
    await _walletBox.put('balance_paise', balancePaise);
  }

  // --- Reset All Data ---
  Future<void> resetAllData() async {
    await _watchlistsBox.clear();
    await _holdingsBox.clear();
    await _ordersBox.clear();
    await _walletBox.clear();
    await _seedDefaultsIfEmpty();
  }
}
