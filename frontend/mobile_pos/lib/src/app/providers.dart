import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/datasources/database_service.dart';
import '../data/datasources/file_service.dart';
import '../data/datasources/receipt_service.dart';
import '../data/datasources/sync_api_service.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/sales_repository.dart';
import '../data/models/app_settings.dart';
import '../data/repositories/settings_repository.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/cart/application/cart_controller.dart';
import '../features/products/application/products_controller.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/sync/application/sync_controller.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService.instance;
});

final fileServiceProvider = Provider<FileService>((ref) => FileService());
final receiptServiceProvider = Provider<ReceiptService>((ref) => ReceiptService());
final syncApiServiceProvider = Provider<SyncApiService>((ref) => SyncApiService());

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(databaseServiceProvider),
    ref.watch(syncApiServiceProvider),
  );
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(
    ref.watch(databaseServiceProvider),
    ref.watch(fileServiceProvider),
    ref.watch(syncApiServiceProvider),
  );
});

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(
    ref.watch(databaseServiceProvider),
    ref.watch(fileServiceProvider),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(
    ref.watch(databaseServiceProvider),
    ref.watch(syncApiServiceProvider),
  );
});

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, AsyncValue<AppSettings>>((ref) {
  return SettingsController(ref.watch(settingsRepositoryProvider));
});

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

final productsControllerProvider =
    StateNotifierProvider.autoDispose<ProductsController, ProductsState>((ref) {
  return ProductsController(ref.watch(productRepositoryProvider))..load();
});

final cartControllerProvider = StateNotifierProvider<CartController, CartState>((ref) {
  return CartController(
    ref.watch(salesRepositoryProvider),
    ref.watch(receiptServiceProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

final syncControllerProvider = StateNotifierProvider<SyncController, SyncState>((ref) {
  return SyncController(
    ref.watch(salesRepositoryProvider),
    ref.watch(productRepositoryProvider),
    ref.watch(settingsRepositoryProvider),
    ref.watch(syncApiServiceProvider),
  );
});

final reportControllerProvider = FutureProvider.autoDispose<DailySalesReport>((ref) async {
  return ref.watch(salesRepositoryProvider).loadTodayReport();
});
