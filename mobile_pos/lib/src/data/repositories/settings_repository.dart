import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../datasources/database_service.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._databaseService);

  final DatabaseService _databaseService;

  Future<AppSettings> load() async {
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
    );
  }

  Future<void> save(AppSettings settings) async {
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
    await batch.commit(noResult: true);
  }
}
