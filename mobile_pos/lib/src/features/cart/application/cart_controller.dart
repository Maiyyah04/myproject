import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../data/datasources/receipt_service.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/product.dart';
import '../../../data/models/sale.dart';
import '../../../data/models/sale_item.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../../data/repositories/settings_repository.dart';

class CartLine {
  const CartLine({
    required this.product,
    required this.quantity,
  });

  final Product product;
  final int quantity;

  double get lineTotal => quantity * product.price;

  CartLine copyWith({int? quantity}) {
    return CartLine(product: product, quantity: quantity ?? this.quantity);
  }
}

class CartState {
  const CartState({
    this.items = const <CartLine>[],
    this.cashReceived = 0,
    this.processing = false,
  });

  final List<CartLine> items;
  final double cashReceived;
  final bool processing;

  double subtotal() {
    return items.fold(0, (sum, item) => sum + item.lineTotal);
  }

  CartState copyWith({
    List<CartLine>? items,
    double? cashReceived,
    bool? processing,
  }) {
    return CartState(
      items: items ?? this.items,
      cashReceived: cashReceived ?? this.cashReceived,
      processing: processing ?? this.processing,
    );
  }
}

class CartController extends StateNotifier<CartState> {
  CartController(
    this._salesRepository,
    this._receiptService,
    this._settingsRepository,
  ) : super(const CartState());

  final SalesRepository _salesRepository;
  final ReceiptService _receiptService;
  final SettingsRepository _settingsRepository;
  final Uuid _uuid = const Uuid();

  void addProduct(Product product) {
    final existing = state.items.firstWhereOrNull((item) => item.product.id == product.id);
    final currentQty = existing?.quantity ?? 0;

    if (currentQty + 1 > product.stockQuantity) {
      return;
    }

    if (existing == null) {
      state = state.copyWith(
        items: <CartLine>[...state.items, CartLine(product: product, quantity: 1)],
      );
      return;
    }
    updateQuantity(product.id, existing.quantity + 1);
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }

    final item = state.items.firstWhereOrNull((i) => i.product.id == productId);
    if (item != null && quantity > item.product.stockQuantity) {
      return;
    }

    state = state.copyWith(
      items: state.items
          .map((item) => item.product.id == productId ? item.copyWith(quantity: quantity) : item)
          .toList(),
    );
  }

  void removeItem(String productId) {
    state = state.copyWith(
      items: state.items.where((item) => item.product.id != productId).toList(),
    );
  }

  void setCashReceived(String value) {
    state = state.copyWith(cashReceived: double.tryParse(value) ?? 0);
  }

  double calculateTax(double taxRate) => state.subtotal() * taxRate;
  double total(double taxRate) => state.subtotal() + calculateTax(taxRate);
  double change(double taxRate) => state.cashReceived - total(taxRate);

  Future<Sale?> checkout(AppUser cashier, {bool printReceipt = false}) async {
    if (state.items.isEmpty) {
      return null;
    }
    final AppSettings settings = await _settingsRepository.load();
    final subtotal = state.subtotal();
    const tax = 0.0; // Tax is no longer charged to the customer
    final totalAmount = subtotal;
    if (state.cashReceived < totalAmount) {
      return null;
    }
    state = state.copyWith(processing: true);
    final saleId = _uuid.v4();
    final sale = Sale(
      id: saleId,
      cashierId: cashier.id,
      cashierName: cashier.name,
      subtotal: subtotal,
      tax: tax,
      total: totalAmount,
      cashReceived: state.cashReceived,
      changeGiven: state.cashReceived - totalAmount,
      createdAt: DateTime.now().toIso8601String(),
      items: state.items
          .map(
            (line) => SaleItem(
              id: _uuid.v4(),
              saleId: saleId,
              productId: line.product.id,
              productName: line.product.name,
              quantity: line.quantity,
              unitPrice: line.product.price,
              lineTotal: line.lineTotal,
            ),
          )
          .toList(),
    );
    await _salesRepository.saveSale(sale);
    if (printReceipt) {
      try {
        await _receiptService.printReceipt(sale, settings);
      } catch (_) {
        // A printer error should not prevent the sale from being completed.
      }
    }
    state = const CartState();
    return sale;
  }
}
