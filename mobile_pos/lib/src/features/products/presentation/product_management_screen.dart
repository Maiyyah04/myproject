import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../data/models/product.dart';

class ProductManagementScreen extends ConsumerStatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  ConsumerState<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState
    extends ConsumerState<ProductManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsControllerProvider);
    final double width = MediaQuery.of(context).size.width;
    final bool compact = width < 900;
    final List<Product> products = state.products;
    final List<String> categories = <String>[
      'All',
      ...{for (final product in products) product.category}.toList()..sort(),
    ];
    if (!categories.contains(_selectedCategory)) {
      _selectedCategory = 'All';
    }
    final List<Product> filtered = _selectedCategory == 'All'
        ? products
        : products.where((product) => product.category == _selectedCategory).toList();
    final int lowStock = products.where((product) => product.stockQuantity <= 10).length;
    final double stockValue = products.fold<double>(
      0,
      (sum, product) => sum + (product.stockQuantity * product.price),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFF0F172A), Color(0xFF1E293B)],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Inventory Command Center',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Manage pricing, barcode quality, stock exposure, and CSV imports from one place.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  _StatCard(label: 'Products', value: '${products.length}'),
                  _StatCard(label: 'Low Stock', value: '$lowStock'),
                  _StatCard(label: 'Inventory Value', value: stockValue.toStringAsFixed(0)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            SizedBox(
              width: compact ? width - 24 : (width - 430).clamp(320.0, 920.0),
              child: TextField(
                controller: _searchController,
                onChanged: (value) =>
                    ref.read(productsControllerProvider.notifier).load(value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search by name or barcode',
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => ref.read(productsControllerProvider.notifier).importCsv(),
              icon: const Icon(Icons.upload_file),
              label: const Text('Import CSV'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showEditor(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final String category = categories[index];
              return ChoiceChip(
                label: Text(category),
                selected: _selectedCategory == category,
                onSelected: (_) => setState(() => _selectedCategory = category),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: state.loading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? const _ProductsEmptyState()
                  : GridView.builder(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: compact ? 460 : 380,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: compact ? 1.62 : 1.42,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final Product product = filtered[index];
                        final bool low = product.stockQuantity <= 10;
                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x11000000),
                                blurRadius: 18,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(child: Text(product.category)),
                                  Text(
                                    low ? 'Low ${product.stockQuantity}' : 'Stock ${product.stockQuantity}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: low
                                          ? const Color(0xFFB91C1C)
                                          : const Color(0xFF166534),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(product.barcode),
                              const Spacer(),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${product.price.toStringAsFixed(0)} TZS',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _showEditor(context, ref, product),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    onPressed: () => ref
                                        .read(productsControllerProvider.notifier)
                                        .delete(product.id),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Future<void> _showEditor(
    BuildContext context,
    WidgetRef ref, [
    Product? product,
  ]) async {
    final TextEditingController nameController =
        TextEditingController(text: product?.name ?? '');
    final TextEditingController barcodeController =
        TextEditingController(text: product?.barcode ?? '');
    final TextEditingController priceController =
        TextEditingController(text: product?.price.toStringAsFixed(0) ?? '');
    final TextEditingController stockController =
        TextEditingController(text: product?.stockQuantity.toString() ?? '');
    final TextEditingController categoryController =
        TextEditingController(text: product?.category ?? '');

    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  product == null ? 'Add Product' : 'Edit Product',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: barcodeController,
                  decoration: const InputDecoration(labelText: 'Barcode'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Price'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: stockController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock quantity'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () async {
                        await ref.read(productsControllerProvider.notifier).save(
                              id: product?.id,
                              name: nameController.text.trim(),
                              barcode: barcodeController.text.trim(),
                              price: double.tryParse(priceController.text.trim()) ?? 0,
                              stockQuantity:
                                  int.tryParse(stockController.text.trim()) ?? 0,
                              category: categoryController.text.trim(),
                            );
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                      },
                      child: const Text('Save Product'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _ProductsEmptyState extends StatelessWidget {
  const _ProductsEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.inventory_outlined, size: 48, color: Color(0xFF0F766E)),
            const SizedBox(height: 12),
            Text(
              'No products found',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            const Text('Try another search or import a CSV product sheet.'),
          ],
        ),
      ),
    );
  }
}
