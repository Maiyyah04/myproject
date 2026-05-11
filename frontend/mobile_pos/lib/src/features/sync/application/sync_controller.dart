import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/datasources/sync_api_service.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../../data/repositories/settings_repository.dart';

class SyncState {
  const SyncState({
    this.running = false,
    this.message = 'Idle',
  });

  final bool running;
  final String message;

  SyncState copyWith({bool? running, String? message}) {
    return SyncState(
      running: running ?? this.running,
      message: message ?? this.message,
    );
  }
}

class SyncController extends StateNotifier<SyncState> {
  SyncController(
    this._salesRepository,
    this._productRepository,
    this._settingsRepository,
    this._apiService,
  ) : super(const SyncState());

  final SalesRepository _salesRepository;
  final ProductRepository _productRepository;
  final SettingsRepository _settingsRepository;
  final SyncApiService _apiService;

  Future<void> syncNow() async {
    state = state.copyWith(running: true, message: 'Checking connection...');
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      state = state.copyWith(running: false, message: 'Offline');
      return;
    }

    try {
      final sales = await _salesRepository.unsyncedSales();
      if (sales.isNotEmpty) {
        await _apiService.pushSales(sales);
        await _salesRepository.markSalesSynced(sales.map((sale) => sale.id).toList());
      }

      final productsToPush = await _productRepository.getProducts();
      for (final product in productsToPush) {
        try {
          await _apiService.upsertProduct(product);
        } catch (_) {}
      }

      final products = await _apiService.pullProducts();
      await _productRepository.upsertAll(products);

      final localSettings = await _settingsRepository.load();
      final remoteSettings = await _apiService.pullSettings();
      await _settingsRepository.save(
        (remoteSettings ?? localSettings).copyWith(
          bluetoothPrinterName: localSettings.bluetoothPrinterName,
          darkMode: localSettings.darkMode,
          lastSyncAt: DateTime.now().toIso8601String(),
        ),
      );
      state = state.copyWith(running: false, message: 'Sync complete');
    } catch (error) {
      state = state.copyWith(running: false, message: 'Sync failed');
    }
  }
}
