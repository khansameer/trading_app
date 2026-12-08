import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/holding_model.dart';
import '../../../domain/models/order_model.dart';
import '../../../domain/models/stock_model.dart';
import '../../../providers/providers.dart';

class TradingTicketScreen extends ConsumerStatefulWidget {
  final String symbol;

  const TradingTicketScreen({
    super.key,
    required this.symbol,
  });

  @override
  ConsumerState<TradingTicketScreen> createState() => _TradingTicketScreenState();
}

class _TradingTicketScreenState extends ConsumerState<TradingTicketScreen> {
  OrderSide _orderSide = OrderSide.buy;
  final TextEditingController _qtyController = TextEditingController(text: '1');
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  int get _quantity {
    final text = _qtyController.text.trim();
    return int.tryParse(text) ?? 0;
  }

  void _validateInput(StockModel stock, Money walletBalance, int currentHoldingQty) {
    final qty = _quantity;
    if (qty <= 0) {
      setState(() {
        _errorMessage = 'Please enter a valid quantity greater than 0';
      });
      return;
    }

    if (_orderSide == OrderSide.buy) {
      final estimatedValue = Money.fromPaise(qty * stock.lastTradedPrice.paise);
      if (estimatedValue > walletBalance) {
        setState(() {
          _errorMessage =
              'Insufficient balance. Order requires ${estimatedValue.formatted}, available: ${walletBalance.formatted}';
        });
        return;
      }
    } else {
      if (qty > currentHoldingQty) {
        setState(() {
          _errorMessage =
              'Insufficient holdings. You own $currentHoldingQty shares, trying to sell $qty';
        });
        return;
      }
    }

    setState(() {
      _errorMessage = null;
    });
  }

  Future<void> _submitOrder(StockModel stock, Money walletBalance, int currentHoldingQty) async {
    _validateInput(stock, walletBalance, currentHoldingQty);
    if (_errorMessage != null) return;

    final qty = _quantity;
    if (qty <= 0) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final ltp = stock.lastTradedPrice;
      final totalValue = Money.fromPaise(qty * ltp.paise);
      final uuid = const Uuid().v4().substring(0, 8).toUpperCase();

      if (_orderSide == OrderSide.buy) {
        final success = await ref.read(walletProvider.notifier).deductBalance(totalValue);
        if (!success) {
          setState(() {
            _errorMessage = 'Insufficient wallet balance.';
            _isSubmitting = false;
          });
          return;
        }

        await ref.read(holdingsProvider.notifier).updateHoldingOnBuy(
              symbol: stock.symbol,
              companyName: stock.name,
              buyQty: qty,
              buyPrice: ltp,
            );

        final order = OrderModel(
          id: 'ORD-$uuid',
          symbol: stock.symbol,
          companyName: stock.name,
          side: OrderSide.buy,
          quantity: qty,
          executionPricePaise: ltp.paise,
          totalAmountPaise: totalValue.paise,
          timestamp: DateTime.now(),
        );

        await ref.read(ordersProvider.notifier).addOrder(order);
      } else {
        final success = await ref.read(holdingsProvider.notifier).updateHoldingOnSell(
              symbol: stock.symbol,
              sellQty: qty,
            );

        if (!success) {
          setState(() {
            _errorMessage = 'Insufficient holdings quantity.';
            _isSubmitting = false;
          });
          return;
        }

        await ref.read(walletProvider.notifier).addBalance(totalValue);

        final order = OrderModel(
          id: 'ORD-$uuid',
          symbol: stock.symbol,
          companyName: stock.name,
          side: OrderSide.sell,
          quantity: qty,
          executionPricePaise: ltp.paise,
          totalAmountPaise: totalValue.paise,
          timestamp: DateTime.now(),
        );

        await ref.read(ordersProvider.notifier).addOrder(order);
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: (_orderSide == OrderSide.buy ? AppColors.greenUp : AppColors.redDown)
                        .withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 56,
                    color: _orderSide == OrderSide.buy ? AppColors.greenUp : AppColors.redDown,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Order Executed!',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Successfully ${_orderSide == OrderSide.buy ? 'bought' : 'sold'} $qty shares of ${stock.symbol} @ ${ltp.formatted}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(context); // close dialog
                      Navigator.pop(context); // pop screen
                    },
                    child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = ref.watch(stockProvider(widget.symbol));
    final walletBalance = ref.watch(walletProvider);
    final holdings = ref.watch(holdingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (stock == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Trade ${widget.symbol}')),
        body: const Center(child: Text('Stock data unavailable')),
      );
    }

    final currentHolding = holdings.firstWhere(
      (h) => h.symbol == stock.symbol,
      orElse: () => HoldingModel(
        symbol: stock.symbol,
        companyName: stock.name,
        quantity: 0,
        avgPurchasePricePaise: 0,
      ),
    );

    final estimatedOrderValue = Money.fromPaise(_quantity * stock.lastTradedPrice.paise);
    final isBullish = stock.isBullish;
    final isBuy = _orderSide == OrderSide.buy;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stock.symbol, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            Text(stock.name, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live Price Header Card
            Container(
              padding: const EdgeInsets.all(18.0),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131722) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (isBullish ? AppColors.greenUp : AppColors.redDown).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Market Price (LTP)', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        stock.lastTradedPrice.formatted,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          color: isBullish ? AppColors.greenUp : AppColors.redDown,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        stock.priceChange.formattedWithSign,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isBullish ? AppColors.greenUp : AppColors.redDown,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isBullish ? AppColors.greenUp : AppColors.redDown).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${stock.percentageChange >= 0 ? '+' : ''}${stock.percentageChange.toStringAsFixed(2)}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: isBullish ? AppColors.greenUp : AppColors.redDown,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Buy / Sell Side Selector Buttons
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1F2C) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _orderSide = OrderSide.buy;
                          _errorMessage = null;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isBuy ? AppColors.greenUp : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: isBuy
                              ? [
                                  BoxShadow(
                                    color: AppColors.greenUp.withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : [],
                        ),
                        child: Center(
                          child: Text(
                            'BUY',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: isBuy ? Colors.white : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _orderSide = OrderSide.sell;
                          _errorMessage = null;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !isBuy ? AppColors.redDown : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: !isBuy
                              ? [
                                  BoxShadow(
                                    color: AppColors.redDown.withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : [],
                        ),
                        child: Center(
                          child: Text(
                            'SELL',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: !isBuy ? Colors.white : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Financial Info Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131722) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined, size: 16, color: AppColors.accentBlue),
                      const SizedBox(width: 6),
                      Text(
                        'Cash: ${walletBalance.formatted}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.pie_chart_outline, size: 16, color: Colors.orange),
                      const SizedBox(width: 6),
                      Text(
                        'Owned: ${currentHolding.quantity} Qty',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quantity Input Box
            const Text('Quantity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.outlined(
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.remove_rounded),
                  onPressed: () {
                    if (_quantity > 1) {
                      _qtyController.text = (_quantity - 1).toString();
                      setState(() {
                        _errorMessage = null;
                      });
                    }
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                    onChanged: (_) {
                      setState(() {
                        _errorMessage = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.outlined(
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () {
                    _qtyController.text = (_quantity + 1).toString();
                    setState(() {
                      _errorMessage = null;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Order Value Summary Box
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF202634) : Colors.grey.shade200,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Estimated Order Value', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
                      Text(
                        estimatedOrderValue.formatted,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isBuy ? 'Cash After Buy' : 'Cash After Sell',
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      Text(
                        isBuy
                            ? (walletBalance - estimatedOrderValue).formatted
                            : (walletBalance + estimatedOrderValue).formatted,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Error Display Banner
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.redDown.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.redDown.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.redDown, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: AppColors.redDown, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

            // Big Action Button
            SizedBox(
              height: 54,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isBuy ? AppColors.greenUp : AppColors.redDown,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isSubmitting
                    ? null
                    : () => _submitOrder(stock, walletBalance, currentHolding.quantity),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : Text(
                        '${isBuy ? 'BUY' : 'SELL'} ${stock.symbol}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
