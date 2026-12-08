import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/holding_model.dart';
import '../../../providers/providers.dart';

enum PortfolioSort { pnlDesc, pnlAsc, symbolAsc, valueDesc }

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  PortfolioSort _selectedSort = PortfolioSort.pnlDesc;

  @override
  Widget build(BuildContext context) {
    final holdings = ref.watch(holdingsProvider);
    final marketService = ref.watch(marketDataServiceProvider);

    // Watch live market stream for updates
    ref.watch(allStocksStreamProvider);

    if (holdings.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Portfolio')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.accentBlue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.pie_chart_outline, size: 64, color: AppColors.accentBlue),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Your Portfolio is Empty',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Executed buy orders from Watchlist or Market will appear here with live P&L tracking.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    context.go('/watchlist');
                  },
                  icon: const Icon(Icons.show_chart_rounded),
                  label: const Text('Explore Watchlist', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Calculate Portfolio Metrics
    int totalInvestedPaise = 0;
    int currentPortfolioValuePaise = 0;

    final sortedHoldings = List<HoldingModel>.from(holdings);

    for (final holding in sortedHoldings) {
      final stock = marketService.getStock(holding.symbol);
      final ltp = stock?.lastTradedPrice ?? holding.avgPurchasePrice;
      totalInvestedPaise += holding.investedValue.paise;
      currentPortfolioValuePaise += holding.calculateCurrentValue(ltp).paise;
    }

    final totalInvested = Money.fromPaise(totalInvestedPaise);
    final currentPortfolioValue = Money.fromPaise(currentPortfolioValuePaise);
    final totalPnL = currentPortfolioValue - totalInvested;
    final totalPnLPercent = totalInvestedPaise == 0
        ? 0.0
        : ((currentPortfolioValuePaise - totalInvestedPaise) / totalInvestedPaise) * 100.0;
    final isTotalProfitable = totalPnL.paise >= 0;

    // Sort Holdings
    sortedHoldings.sort((a, b) {
      final stockA = marketService.getStock(a.symbol);
      final ltpA = stockA?.lastTradedPrice ?? a.avgPurchasePrice;
      final pnlA = a.calculateProfitLoss(ltpA).paise;
      final valA = a.calculateCurrentValue(ltpA).paise;

      final stockB = marketService.getStock(b.symbol);
      final ltpB = stockB?.lastTradedPrice ?? b.avgPurchasePrice;
      final pnlB = b.calculateProfitLoss(ltpB).paise;
      final valB = b.calculateCurrentValue(ltpB).paise;

      switch (_selectedSort) {
        case PortfolioSort.pnlDesc:
          return pnlB.compareTo(pnlA);
        case PortfolioSort.pnlAsc:
          return pnlA.compareTo(pnlB);
        case PortfolioSort.symbolAsc:
          return a.symbol.compareTo(b.symbol);
        case PortfolioSort.valueDesc:
          return valB.compareTo(valA);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio Dashboard'),
        actions: [
          PopupMenuButton<PortfolioSort>(
            icon: const Icon(Icons.sort_rounded),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            tooltip: 'Sort Holdings',
            initialValue: _selectedSort,
            onSelected: (sort) {
              setState(() {
                _selectedSort = sort;
              });
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: PortfolioSort.pnlDesc,
                child: Text('Sort by P&L (High to Low)'),
              ),
              PopupMenuItem(
                value: PortfolioSort.pnlAsc,
                child: Text('Sort by P&L (Low to High)'),
              ),
              PopupMenuItem(
                value: PortfolioSort.symbolAsc,
                child: Text('Sort by Symbol (A-Z)'),
              ),
              PopupMenuItem(
                value: PortfolioSort.valueDesc,
                child: Text('Sort by Current Value'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Portfolio Hero Summary Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isTotalProfitable
                    ? [const Color(0xFF006644), const Color(0xFF00B074)]
                    : [const Color(0xFF991B1B), const Color(0xFFFF3B30)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: (isTotalProfitable ? AppColors.greenUp : AppColors.redDown)
                      .withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PORTFOLIO VALUE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isTotalProfitable ? Icons.trending_up : Icons.trending_down,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${totalPnLPercent >= 0 ? '+' : ''}${totalPnLPercent.toStringAsFixed(2)}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  currentPortfolioValue.formatted,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
                const Divider(color: Colors.white24, height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Invested', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(
                          totalInvested.formatted,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Overall P&L', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(
                          totalPnL.formattedWithSign,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Holdings List Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Holdings (${sortedHoldings.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  _selectedSort == PortfolioSort.pnlDesc
                      ? 'Sorted: P&L ↓'
                      : _selectedSort == PortfolioSort.symbolAsc
                          ? 'Sorted: A-Z'
                          : _selectedSort == PortfolioSort.valueDesc
                              ? 'Sorted: Value ↓'
                              : 'Sorted: P&L ↑',
                  style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Holdings Cards List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: sortedHoldings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final holding = sortedHoldings[index];
                final stock = marketService.getStock(holding.symbol);
                final ltp = stock?.lastTradedPrice ?? holding.avgPurchasePrice;
                final currentValue = holding.calculateCurrentValue(ltp);
                final pnl = holding.calculateProfitLoss(ltp);
                final pnlPercent = holding.calculateProfitLossPercentage(ltp);
                final isHoldingProfitable = pnl.paise >= 0;

                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      context.push('/trade/${holding.symbol}');
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    holding.symbol,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${holding.quantity} Shares • Avg ${holding.avgPurchasePrice.formatted}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    currentValue.formatted,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'monospace'),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'LTP: ${ltp.formatted}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey, fontFamily: 'monospace'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Invested: ${holding.investedValue.formatted}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: (isHoldingProfitable ? AppColors.greenUp : AppColors.redDown)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'P&L: ${pnl.formattedWithSign} (${pnlPercent >= 0 ? '+' : ''}${pnlPercent.toStringAsFixed(2)}%)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isHoldingProfitable ? AppColors.greenUp : AppColors.redDown,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
