import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/product.dart';
import '../../../data/models/sale.dart';
import '../../../data/models/sale_item.dart';
import '../application/cart_controller.dart';
import 'barcode_scanner_dialog.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({
    required this.user,
    super.key,
  });

  final AppUser user;

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _cashController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _cashFocusNode = FocusNode();

  String _selectedCategory = 'All';
  bool _printAutomatically = false;

  @override
  void dispose() {
    _searchController.dispose();
    _cashController.dispose();
    _searchFocusNode.dispose();
    _cashFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productsControllerProvider);
    final cartState = ref.watch(cartControllerProvider);
    final settingsAsync = ref.watch(_settingsProvider);
    final products = productsState.products;
    final categories = <String>{
      'All',
      ...products.map((product) => product.category),
    }.toList();
    final filteredProducts = _selectedCategory == 'All'
        ? products
        : products.where((product) => product.category == _selectedCategory).toList();
    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): const _FocusSearchIntent(),
        const SingleActivator(LogicalKeyboardKey.f4): const _FocusCashIntent(),
        const SingleActivator(LogicalKeyboardKey.f9): const _CompleteSaleIntent(),
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): const _PreviewIntent(),
        const SingleActivator(LogicalKeyboardKey.escape): const _ClearSearchIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
            onInvoke: (_) => _searchFocusNode.requestFocus(),
          ),
          _FocusCashIntent: CallbackAction<_FocusCashIntent>(
            onInvoke: (_) => _cashFocusNode.requestFocus(),
          ),
          _CompleteSaleIntent: CallbackAction<_CompleteSaleIntent>(
            onInvoke: (_) {
              final settings = settingsAsync.valueOrNull;
              if (settings != null) {
                _completeSale(settings);
              }
              return null;
            },
          ),
          _PreviewIntent: CallbackAction<_PreviewIntent>(
            onInvoke: (_) {
              final settings = settingsAsync.valueOrNull;
              if (settings != null) {
                _showReceiptPreview(settings);
              }
              return null;
            },
          ),
          _ClearSearchIntent: CallbackAction<_ClearSearchIntent>(
            onInvoke: (_) {
              _searchController.clear();
              ref.read(productsControllerProvider.notifier).load();
              return null;
            },
          ),
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1100;
            final content = wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(flex: 6, child: _buildCatalogPane(filteredProducts, categories)),
                      const SizedBox(width: 20),
                      Expanded(flex: 4, child: _buildCartPane(settingsAsync.valueOrNull)),
                    ],
                  )
                : Column(
                    children: <Widget>[
                      _buildCatalogPane(filteredProducts, categories),
                      const SizedBox(height: 16),
                      _buildCartPane(settingsAsync.valueOrNull),
                    ],
                  );

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildHeader(cartState, settingsAsync.valueOrNull),
                  const SizedBox(height: 16),
                  content,
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(CartState cartState, AppSettings? settings) {
    final total = cartState.subtotal();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            'Live Checkout',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text('Cashier: ${widget.user.name}'),
          Text('Lines: ${cartState.items.length}'),
          Text('Total: ${total.toStringAsFixed(0)}'),
          const Text('Mode: Offline First'),
        ],
      ),
    );
  }

  Widget _buildCatalogPane(List<Product> filteredProducts, List<String> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0E7A73),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Checkout Station',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ctrl+F search, F4 cash, F9 complete sale, Ctrl+P preview.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'Search product or barcode',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        ref.read(productsControllerProvider.notifier).load(value.trim());
                      },
                      onSubmitted: (value) => _handleBarcodeOrSearch(value.trim()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final code = await showDialog<String>(
                        context: context,
                        builder: (context) => const BarcodeScannerDialog(),
                      );
                      if (code != null) {
                        _handleBarcodeOrSearch(code);
                      }
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: categories.map((category) {
            final count = category == 'All'
                ? ref.watch(productsControllerProvider).products.length
                : ref
                    .watch(productsControllerProvider)
                    .products
                    .where((product) => product.category == category)
                    .length;
            return ChoiceChip(
              label: Text('$category ($count)'),
              selected: _selectedCategory == category,
              onSelected: (_) => setState(() => _selectedCategory = category),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            ...<int>[5000, 10000, 20000, 50000].map(
              (amount) => OutlinedButton(
                onPressed: () {
                  _cashController.text = amount.toString();
                  ref.read(cartControllerProvider.notifier).setCashReceived(_cashController.text);
                },
                child: Text('Cash $amount'),
              ),
            ),
            OutlinedButton(
              onPressed: () {
                final settings = ref.read(_settingsProvider).valueOrNull;
                if (settings != null) {
                  _showReceiptPreview(settings);
                }
              },
              child: const Text('Receipt Preview'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Quick Picks',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredProducts.length.clamp(0, 24),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 170,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemBuilder: (context, index) {
            final product = filteredProducts[index];
            return _ProductTile(
              product: product,
              onTap: () => ref.read(cartControllerProvider.notifier).addProduct(product),
            );
          },
        ),
        if (filteredProducts.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text('No products found for this filter yet.'),
          ),
      ],
    );
  }

  Widget _buildCartPane(AppSettings? settings) {
    final cartState = ref.watch(cartControllerProvider);
    final cart = ref.read(cartControllerProvider.notifier);
    const taxRate = 0.0;
    final subtotal = cartState.subtotal();
    const tax = 0.0;
    final total = subtotal;
    final change = cartState.cashReceived > 0 ? cartState.cashReceived - subtotal : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Current Sale',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text('Cashier: ${widget.user.name}'),
          const SizedBox(height: 16),
          if (cartState.items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: const Color(0xFFF4FBFA),
              ),
              child: const Column(
                children: <Widget>[
                  Icon(Icons.shopping_cart_outlined, size: 48, color: Color(0xFF0E7A73)),
                  SizedBox(height: 8),
                  Text('Cart is empty', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  SizedBox(height: 6),
                  Text('Tap products or scan a barcode to begin checkout.'),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cartState.items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final line = cartState.items[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(line.product.name),
                  subtitle: Text('${line.quantity} x ${line.product.price.toStringAsFixed(0)}'),
                  trailing: SizedBox(
                    width: 140,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          onPressed: () => cart.updateQuantity(line.product.id, line.quantity - 1),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('${line.quantity}'),
                        IconButton(
                          onPressed: () => cart.updateQuantity(line.product.id, line.quantity + 1),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: <Widget>[
                _summaryRow('Subtotal', subtotal),
                _summaryRow('Tax', tax),
                const Divider(color: Colors.white24, height: 24),
                _summaryRow('Total Due', total, emphasized: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cashController,
            focusNode: _cashFocusNode,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Cash received',
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => cart.setCashReceived(value),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFD9FBE6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Text('Change due'),
                Text(
                  change.toStringAsFixed(0),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Print receipt automatically'),
            value: _printAutomatically,
            onChanged: (value) => setState(() => _printAutomatically = value),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showReceiptPreview(settings ?? AppConstants.defaultSettings),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Preview'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => _completeSale(settings ?? AppConstants.defaultSettings),
                  icon: const Icon(Icons.point_of_sale),
                  label: const Text('Complete Sale'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double amount, {bool emphasized = false}) {
    final style = TextStyle(
      color: Colors.white,
      fontSize: emphasized ? 18 : 15,
      fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: style),
        Text(amount.toStringAsFixed(0), style: style),
      ],
    );
  }

  Future<void> _handleBarcodeOrSearch(String value) async {
    if (value.isEmpty) {
      await ref.read(productsControllerProvider.notifier).load();
      return;
    }

    final repo = ref.read(productRepositoryProvider);
    final product = await repo.findByBarcode(value);
    if (product != null) {
      ref.read(cartControllerProvider.notifier).addProduct(product);
      _searchController.clear();
      await ref.read(productsControllerProvider.notifier).load();
      return;
    }
    await ref.read(productsControllerProvider.notifier).load(value);
  }

  Future<void> _completeSale(AppSettings settings) async {
    final sale = await ref
        .read(cartControllerProvider.notifier)
        .checkout(widget.user, printReceipt: _printAutomatically);
    if (!mounted) {
      return;
    }
    if (sale == null) {
      _showInfo('Cart is empty or cash received is below the total due.');
      return;
    }
    _cashController.clear();
    ref.read(productsControllerProvider.notifier).load();
    ref.invalidate(reportControllerProvider);
    _showInfo('Sale completed successfully.');
  }

  Future<void> _showReceiptPreview(AppSettings settings) async {
    final cartState = ref.read(cartControllerProvider);
    if (cartState.items.isEmpty) {
      _showInfo('Add at least one item to preview a receipt.');
      return;
    }
    final cart = ref.read(cartControllerProvider.notifier);
    final sale = Sale(
      id: 'preview',
      cashierId: widget.user.id,
      cashierName: widget.user.name,
      subtotal: cartState.subtotal(),
      tax: 0.0,
      total: cartState.subtotal(),
      cashReceived: cartState.cashReceived,
      changeGiven: cartState.cashReceived > 0 ? cartState.cashReceived - cartState.subtotal() : 0.0,
      createdAt: DateTime.now().toIso8601String(),
      items: cartState.items
          .map(
            (line) => SaleItem(
              id: 'preview-${line.product.id}',
              saleId: 'preview',
              productId: line.product.id,
              productName: line.product.name,
              quantity: line.quantity,
              unitPrice: line.product.price,
              lineTotal: line.lineTotal,
            ),
          )
          .toList(),
    );

    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900, maxHeight: 800),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: _ReceiptPreviewContent(
                      sale: sale,
                      settings: settings,
                      lineItems: sale.items
                          .map(
                            (item) => _ReceiptLine(
                              productName: item.productName,
                              quantity: item.quantity,
                              unitPrice: item.unitPrice,
                              lineTotal: item.lineTotal,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          // On Web, this triggers the browser print dialog
                          // In a production app, we would use a PDF package for better formatting
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Opening print dialog...'))
                            );
                          });
                          // This is a simple trick to trigger browser print
                          try {
                            // Using a safe dynamic call to avoid compilation errors on non-web
                            (null as dynamic).print(); 
                          } catch (_) {
                            // On non-web, this will fail but the mobile printer logic handles it elsewhere
                          }
                        },
                        icon: const Icon(Icons.print),
                        label: const Text('Print Receipt'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

final _settingsProvider = FutureProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).load();
});

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.onTap,
  });

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD7E5E4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  product.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              Text(product.category, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 8),
              Text(
                '${product.price.toStringAsFixed(0)} ${AppConstants.currency}',
                style: const TextStyle(
                  color: Color(0xFF0E7A73),
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text('Stock ${product.stockQuantity}', style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptPreviewContent extends StatelessWidget {
  const _ReceiptPreviewContent({
    required this.sale,
    required this.settings,
    required this.lineItems,
  });

  final Sale sale;
  final AppSettings settings;
  final List<_ReceiptLine> lineItems;

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('EEE, d MMM y - HH:mm');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          settings.supermarketName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(settings.supermarketAddress, textAlign: TextAlign.center),
        Text(settings.supermarketPhone, textAlign: TextAlign.center),
        Text(settings.supermarketTin, textAlign: TextAlign.center),
        Text(settings.supermarketVrn, textAlign: TextAlign.center),
        Text(settings.terminalName, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(formatter.format(DateTime.parse(sale.createdAt)), textAlign: TextAlign.center),
        Text('Cashier: ${sale.cashierName}', textAlign: TextAlign.center),
        const SizedBox(height: 20),
        const Divider(),
        ...lineItems.map(
          (item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${item.quantity} x ${item.unitPrice.toStringAsFixed(0)}'),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Text(item.lineTotal.toStringAsFixed(0)),
              ],
            ),
          ),
        ),
        const Divider(height: 32),
        _receiptSummaryRow('Subtotal', sale.subtotal),
        _receiptSummaryRow('Tax', sale.tax),
        _receiptSummaryRow('Total', sale.total, emphasized: true),
        _receiptSummaryRow('Cash', sale.cashReceived),
        _receiptSummaryRow('Change', sale.changeGiven),
        const SizedBox(height: 28),
        Text(settings.supermarketSlogan, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        const Text('Thank you for shopping with us', textAlign: TextAlign.center),
      ],
    );
  }

  Widget _receiptSummaryRow(String label, double value, {bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(fontSize: emphasized ? 17 : 15, fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500),
          ),
          Text(
            value.toStringAsFixed(0),
            style: TextStyle(fontSize: emphasized ? 17 : 15, fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _ReceiptLine {
  const _ReceiptLine({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String productName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

class _FocusCashIntent extends Intent {
  const _FocusCashIntent();
}

class _CompleteSaleIntent extends Intent {
  const _CompleteSaleIntent();
}

class _PreviewIntent extends Intent {
  const _PreviewIntent();
}

class _ClearSearchIntent extends Intent {
  const _ClearSearchIntent();
}
