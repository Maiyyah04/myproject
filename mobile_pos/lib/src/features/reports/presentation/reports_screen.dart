import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../data/repositories/sales_repository.dart';

final reportControllerProvider = FutureProvider<DailySalesReport>((ref) async {
  return ref.watch(salesRepositoryProvider).loadTodayReport();
});

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(reportControllerProvider);
    return report.when(
      data: (data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: <Widget>[
                _MetricCard(label: 'Revenue', value: data.totalRevenue.toStringAsFixed(0)),
                _MetricCard(label: 'Transactions', value: data.totalTransactions.toString()),
                _MetricCard(label: 'Top Products', value: data.topProducts.length.toString()),
              ],
            ),
            const SizedBox(height: 24),
            Text('Top-selling products', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: data.topProducts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final product = data.topProducts[index];
                  return Card(
                    child: ListTile(
                      title: Text(product['product_name']! as String),
                      subtitle: Text(
                        'Qty ${product['quantity_sold']} | Revenue ${product['revenue']}',
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
      error: (error, _) => Center(child: Text(error.toString())),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label),
              const SizedBox(height: 12),
              Text(value, style: Theme.of(context).textTheme.headlineMedium),
            ],
          ),
        ),
      ),
    );
  }
}
