import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/money.dart';
import '../../../providers/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletBalance = ref.watch(walletProvider);
    final isStressMode = ref.watch(isStressTestProvider);
    final themeMode = ref.watch(themeModeProvider);
    final holdings = ref.watch(holdingsProvider);
    final marketService = ref.watch(marketDataServiceProvider);

    // Calculate Portfolio Value
    int investedPaise = 0;
    int currentValPaise = 0;
    for (final h in holdings) {
      final stock = marketService.getStock(h.symbol);
      final ltp = stock?.lastTradedPrice ?? h.avgPurchasePrice;
      investedPaise += h.investedValue.paise.toInt();
      currentValPaise += h.calculateCurrentValue(ltp).paise.toInt();
    }

    final totalInvested = Money.fromPaise(investedPaise);
    final portfolioValue = Money.fromPaise(currentValPaise);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // User Avatar Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.blue,
                      child: Icon(Icons.person, size: 32, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Sameer Trader',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pro Trader Account • Single-Session Simulator',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Financial Summary Card
            Card(
              color: Theme.of(context).cardTheme.color,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Financial Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Icon(Icons.account_balance_wallet, color: Colors.blue),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Available Cash Balance', style: TextStyle(color: Colors.grey)),
                        Text(
                          walletBalance.formatted,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Invested Amount', style: TextStyle(color: Colors.grey)),
                        Text(
                          totalInvested.formatted,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Current Portfolio Value', style: TextStyle(color: Colors.grey)),
                        Text(
                          portfolioValue.formatted,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Settings Section
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Market Engine & App Preferences',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(height: 8),

            Card(
              child: Column(
                children: [
                  // Stress Test Switch
                  SwitchListTile(
                    secondary: const Icon(Icons.flash_on, color: Colors.orange),
                    title: const Text('High-Frequency Stress Test Mode'),
                    subtitle: Text(
                      isStressMode
                          ? 'Streaming 50+ ticks/second across market'
                          : 'Standard tick rate (~10 ticks/second)',
                    ),
                    value: isStressMode,
                    onChanged: (val) {
                      ref.read(isStressTestProvider.notifier).toggle();
                    },
                  ),
                  const Divider(height: 1),

                  // Theme Mode Switch
                  SwitchListTile(
                    secondary: Icon(
                      themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode,
                      color: Colors.purple,
                    ),
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Switch between Light and Dark Material 3 theme'),
                    value: themeMode == ThemeMode.dark,
                    onChanged: (val) {
                      ref.read(themeModeProvider.notifier).toggleTheme();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Reset Data Button
            Card(
              child: ListTile(
                leading: const Icon(Icons.restore, color: Colors.red),
                title: const Text('Reset All Demo Data', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                subtitle: const Text('Reset wallet to ₹1,00,000, clear holdings & reset watchlists'),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Reset All Data?'),
                      content: const Text(
                        'This will restore your wallet to ₹1,00,000, delete all holdings, order history, and reset default watchlists.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () async {
                            final storage = ref.read(hiveStorageProvider);
                            await storage.resetAllData();
                            ref.read(watchlistsProvider.notifier).reload();
                            ref.read(holdingsProvider.notifier).reload();
                            ref.read(ordersProvider.notifier).reload();
                            ref.read(walletProvider.notifier).reload();

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Demo data has been reset to defaults')),
                              );
                            }
                          },
                          child: const Text('Reset Now', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // App Specs Info
            const Text(
              'Flutter Trading App v1.0.0\nBuilt with Riverpod, GoRouter, Hive & Material 3',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
