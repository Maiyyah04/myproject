import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../datasources/database_service.dart';
import '../datasources/sync_api_service.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._databaseService, this._syncApiService);

  final DatabaseService _databaseService;
  final SyncApiService _syncApiService;

  Future<AppSettings> load() async {
    try {
      final remoteSettings = await _syncApiService.pullSettings();
      if (remoteSettings != null) {
        await _saveLocal(remoteSettings);
        return remoteSettings;
      }
    } catch (_) {
      // Fall back to locally cached settings when backend is unreachable.
    }

    return _loadLocal();
  }

  Future<AppSettings> _loadLocal() async {
    final db = await _databaseService.database;
    final rows = await db.query('settings');
    final values = <String, String>{
      for (final row in rows) row['key']! as String: row['value']! as String,
    };
    return AppSettings(
      taxRate: double.tryParse(values['tax_rate'] ?? '') ??
          AppConstants.defaultTaxRate,
      darkMode: values['dark_mode'] == 'true',
      bluetoothPrinterName: (values['printer_name'] ?? '').isEmpty
          ? null
          : values['printer_name'],
      lastSyncAt: (values['last_sync_at'] ?? '').isEmpty
          ? null
          : values['last_sync_at'],
      supermarketName: values['supermarket_name'] ?? AppConstants.supermarketName,
      supermarketAddress:
          values['supermarket_address'] ?? AppConstants.supermarketAddress,
      supermarketPhone:
          values['supermarket_phone'] ?? AppConstants.supermarketPhone,
      supermarketTin: values['supermarket_tin'] ?? AppConstants.supermarketTin,
      supermarketVrn: values['supermarket_vrn'] ?? AppConstants.supermarketVrn,
      terminalName: values['terminal_name'] ?? AppConstants.terminalName,
      supermarketSlogan:
          values['supermarket_slogan'] ?? AppConstants.supermarketSlogan,
    );
  }

  Future<void> save(AppSettings settings) async {
    await _saveLocal(settings);

    try {
      await _syncApiService.pushSettings(settings);
    } catch (_) {
      // Keep the app offline-first; local save already succeeded.
    }
  }

  Future<void> _saveLocal(AppSettings settings) async {
    final db = await _databaseService.database;
    final batch = db.batch();
    batch.insert(
      'settings',
      <String, Object?>{'key': 'tax_rate', 'value': settings.taxRate.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{'key': 'dark_mode', 'value': settings.darkMode.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'printer_name',
        'value': settings.bluetoothPrinterName ?? '',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'last_sync_at',
        'value': settings.lastSyncAt ?? '',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'supermarket_name',
        'value': settings.supermarketName,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'supermarket_address',
        'value': settings.supermarketAddress,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'supermarket_phone',
        'value': settings.supermarketPhone,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'supermarket_tin',
        'value': settings.supermarketTin,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'supermarket_vrn',
        'value': settings.supermarketVrn,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'terminal_name',
        'value': settings.terminalName,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'settings',
      <String, Object?>{
        'key': 'supermarket_slogan',
        'value': settings.supermarketSlogan,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await batch.commit(noResult: true);
  }
}
