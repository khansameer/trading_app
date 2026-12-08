import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/stock_model.dart';
import '../../../providers/providers.dart';

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final marketService = ref.watch(marketDataServiceProvider);
    ref.watch(allStocksStreamProvider);

    final allStocks = marketService.currentStocks.values.toList();
    final isStressMode = ref.watch(isStressTestProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Calculate Market Statistics
    final sortedByGain = List<StockModel>.from(allStocks)
      ..sort((a, b) => b.percentageChange.compareTo(a.percentageChange));

    final topGainers = sortedByGain.where((s) => s.percentageChange >= 0).take(3).toList();
    final topLosers = sortedByGain.reversed.where((s) => s.percentageChange < 0).take(3).toList();

    // Simulated Market Indices derived from actual stock ticks
    double sumPct = 0;
    for (final s in allStocks) {
      sumPct += s.percentageChange;
    }
    final avgMarketPct = allStocks.isEmpty ? 0.0 : sumPct / allStocks.length;

    final niftyVal = 22450.0 + (avgMarketPct * 110.0);
    final sensexVal = 73800.0 + (avgMarketPct * 350.0);
    final bankNiftyVal = 47800.0 + (avgMarketPct * 220.0);

    final filteredStocks = allStocks.where((s) {
      final q = _searchQuery.toLowerCase();
      return s.symbol.toLowerCase().contains(q) || s.name.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market Overview'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isStressMode
                  ? Colors.orange.withValues(alpha: 0.15)
                  : AppColors.greenUp.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isStressMode ? Colors.orange : AppColors.greenUp,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.circle,
                  size: 8,
                  color: isStressMode ? Colors.orange : AppColors.greenUp,
                ),
                const SizedBox(width: 6),
                Text(
                  isStressMode ? 'STRESS (50+ Ticks/s)' : 'STREAMING LIVE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isStressMode ? Colors.orange.shade800 : AppColors.greenUp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Market Indices Ticker Strip
            SizedBox(
              height: 82,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildIndexCard('NIFTY 50', niftyVal, avgMarketPct, isDark),
                  const SizedBox(width: 10),
                  _buildIndexCard('SENSEX', sensexVal, avgMarketPct * 0.95, isDark),
                  const SizedBox(width: 10),
                  _buildIndexCard('BANK NIFTY', bankNiftyVal, avgMarketPct * 1.15, isDark),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Search Bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search 10 Master Stocks (e.g. RELIANCE, TCS)...',
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
            const SizedBox(height: 20),

            if (_searchQuery.isEmpty) ...[
              // Top Gainers & Losers Section
              Row(
                children: [
                  Expanded(
                    child: _buildMoversCard(
                      title: 'Top Gainers',
                      icon: Icons.trending_up_rounded,
                      color: AppColors.greenUp,
                      stocks: topGainers,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMoversCard(
                      title: 'Top Losers',
                      icon: Icons.trending_down_rounded,
                      color: AppColors.redDown,
                      stocks: topLosers,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],

            // All Stocks Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Master Stock Tickers (${filteredStocks.length})',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Tap stock to trade',
                  style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Stocks List with Mini Sparkline Chart
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredStocks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final stock = filteredStocks[index];
                final isBullish = stock.isBullish;

                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      context.push('/trade/${stock.symbol}');
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stock.symbol,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  stock.name,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),

                          // Mini Sparkline Area Chart
                          SizedBox(
                            width: 65,
                            height: 32,
                            child: LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: false),
                                titlesData: const FlTitlesData(show: false),
                                borderData: FlBorderData(show: false),
                                lineTouchData: const LineTouchData(enabled: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: _generateSparklineData(stock),
                                    isCurved: true,
                                    color: isBullish ? AppColors.greenUp : AppColors.redDown,
                                    barWidth: 2,
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: (isBullish ? AppColors.greenUp : AppColors.redDown)
                                          .withValues(alpha: 0.12),
                                    ),
                                    dotData: const FlDotData(show: false),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Price & Change
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                stock.lastTradedPrice.formatted,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  fontFamily: 'monospace',
                                  color: isBullish ? AppColors.greenUp : AppColors.redDown,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${stock.percentageChange >= 0 ? '+' : ''}${stock.percentageChange.toStringAsFixed(2)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isBullish ? AppColors.greenUp : AppColors.redDown,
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
          ],
        ),
      ),
    );
  }

  Widget _buildIndexCard(String name, double value, double pct, bool isDark) {
    final isPos = pct >= 0;
    final color = isPos ? AppColors.greenUp : AppColors.redDown;

    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1F2C) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF262D3D) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 2),
          Text(
            value.toStringAsFixed(2),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 2),
          Text(
            '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(2)}%',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: color),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _generateSparklineData(StockModel stock) {
    final base = stock.startingPrice.paise.toDouble();
    final ltp = stock.lastTradedPrice.paise.toDouble();
    final delta = ltp - base;

    return [
      FlSpot(0, base),
      FlSpot(1, base + delta * 0.2),
      FlSpot(2, base + delta * 0.7),
      FlSpot(3, ltp),
    ];
  }

  Widget _buildMoversCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<StockModel> stocks,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (stocks.isEmpty)
            const Text('None', style: TextStyle(fontSize: 12, color: Colors.grey))
          else
            ...stocks.map(
              (s) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.symbol,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    Text(
                      '${s.percentageChange >= 0 ? '+' : ''}${s.percentageChange.toStringAsFixed(2)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
