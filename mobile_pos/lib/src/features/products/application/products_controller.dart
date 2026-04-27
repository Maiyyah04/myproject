import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../data/models/product.dart';
import '../../../data/repositories/product_repository.dart';

class ProductsState {
  const ProductsState({
    this.products = const <Product>[],
    this.query = '',
    this.loading = false,
  });

  final List<Product> products;
  final String query;
  final bool loading;

  ProductsState copyWith({
    List<Product>? products,
    String? query,
    bool? loading,
  }) {
    return ProductsState(
      products: products ?? this.products,
      query: query ?? this.query,
      loading: loading ?? this.loading,
    );
  }
}

class ProductsController extends StateNotifier<ProductsState> {
  ProductsController(this._repository) : super(const ProductsState());

  final ProductRepository _repository;
  final Uuid _uuid = const Uuid();

  Future<void> load([String query = '']) async {
    state = state.copyWith(loading: true, query: query);
    final products = await _repository.getProducts(query: query);
    state = state.copyWith(products: products, loading: false);
  }

  Future<void> save({
    String? id,
    required String name,
    required String barcode,
    required double price,
    required int stockQuantity,
    required String category,
  }) async {
    final product = Product(
      id: id ?? _uuid.v4(),
      name: name,
      barcode: barcode,
      price: price,
      stockQuantity: stockQuantity,
      category: category,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _repository.saveProduct(product);
    await load(state.query);
  }

  Future<void> delete(String id) async {
    await _repository.deleteProduct(id);
    await load(state.query);
  }

  Future<void> importCsv() async {
    await _repository.importCsv();
    await load(state.query);
  }
}
