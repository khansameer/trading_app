import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/stock_model.dart';
import '../../providers/providers.dart';
import '../theme/app_theme.dart';

class StockRowTile extends ConsumerStatefulWidget {
  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  const StockRowTile({
    super.key,
    required this.symbol,
    this.onTap,
    this.trailing,
  });

  @override
  ConsumerState<StockRowTile> createState() => _StockRowTileState();
}

class _StockRowTileState extends ConsumerState<StockRowTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<Color?> _colorAnimation;
  PriceDirection _lastDirection = PriceDirection.unchanged;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: Colors.transparent,
    ).animate(_animController);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _triggerFlash(PriceDirection direction) {
    if (direction == PriceDirection.unchanged) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final flashColor = direction == PriceDirection.up
        ? AppColors.greenUp.withValues(alpha: isDark ? 0.25 : 0.15)
        : AppColors.redDown.withValues(alpha: isDark ? 0.25 : 0.15);

    setState(() {
      _colorAnimation = ColorTween(
        begin: flashColor,
        end: Colors.transparent,
      ).animate(CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ));
    });

    _animController.forward(from: 0.0);
  }

  List<FlSpot> _generateSparklineData(StockModel stock) {
    final base = stock.startingPrice.paise.toDouble();
    final ltp = stock.lastTradedPrice.paise.toDouble();
    final delta = ltp - base;

    return [
      FlSpot(0, base),
      FlSpot(1, base + delta * 0.25),
      FlSpot(2, base + delta * 0.65),
      FlSpot(3, ltp),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final stock = ref.watch(stockProvider(widget.symbol));

    if (stock == null) {
      return const SizedBox.shrink();
    }

    if (stock.lastDirection != _lastDirection) {
      _lastDirection = stock.lastDirection;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _triggerFlash(_lastDirection);
      });
    }

    final isBullish = stock.isBullish;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final badgeColor = isBullish ? AppColors.greenUp : AppColors.redDown;
    final badgeBg = isBullish
        ? (isDark ? AppColors.greenUpDark.withValues(alpha: 0.3) : AppColors.greenUpLight)
        : (isDark ? AppColors.redDownDark.withValues(alpha: 0.3) : AppColors.redDownLight);

    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return Container(
          color: _colorAnimation.value,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              splashColor: badgeColor.withValues(alpha: 0.1),
              highlightColor: badgeColor.withValues(alpha: 0.05),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Row(
                  children: [
                    // Stock Ticker Symbol & Name
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                stock.symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'NSE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            stock.name,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // Embedded Mini Sparkline Chart
                    SizedBox(
                      width: 50,
                      height: 24,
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
                              barWidth: 1.8,
                              dotData: const FlDotData(show: false),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // LTP & Percentage Change Badge
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            fontFamily: 'monospace',
                            color: isBullish ? AppColors.greenUp : AppColors.redDown,
                          ),
                          child: Text(stock.lastTradedPrice.formatted),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isBullish ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                                size: 14,
                                color: badgeColor,
                              ),
                              Text(
                                '${stock.percentageChange >= 0 ? '+' : ''}${stock.percentageChange.toStringAsFixed(2)}%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 8),
                      widget.trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
