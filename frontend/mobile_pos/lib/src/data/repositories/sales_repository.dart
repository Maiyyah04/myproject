import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../datasources/database_service.dart';
import '../datasources/file_service.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../models/sync_queue_item.dart';

class DailySalesReport {
  const DailySalesReport({
    required this.totalSubtotal,
    required this.totalTax,
    required this.totalRevenue,
    required this.totalTransactions,
    required this.topProducts,
  });

  final double totalSubtotal;
  final double totalTax;
  final double totalRevenue;
  final int totalTransactions;
  final List<Map<String, Object?>> topProducts;
}

class SalesRepository {
  SalesRepository(this._databaseService, this._fileService);

  final DatabaseService _databaseService;
  final FileService _fileService;
  final Uuid _uuid = const Uuid();

  Future<void> saveSale(Sale sale) async {
    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.insert('sales', sale.toMap());
      for (final item in sale.items) {
        await txn.insert('sale_items', item.toMap());
        
        // Fetch current product to ensure we have the latest stock count
        final productRows = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: <Object?>[item.productId],
        );
        
        if (productRows.isNotEmpty) {
          final currentStock = productRows.first['stock_quantity'] as int;
          await txn.update(
            'products',
            <String, Object?>{
              'stock_quantity': currentStock - item.quantity,
              'updated_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: <Object?>[item.productId],
          );
        }
      }
      await txn.insert(
        'sync_queue',
        SyncQueueItem(
          id: _uuid.v4(),
          entity: 'sale',
          operation: 'create',
          payload: jsonEncode(<String, dynamic>{
            ...sale.toMap(),
            'items': sale.items.map((item) => item.toMap()).toList(),
          }),
          createdAt: DateTime.now().toIso8601String(),
        ).toMap(),
      );
    });
  }

  Future<List<Sale>> unsyncedSales() async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'sales',
      where: 'sync_status != ?',
      whereArgs: <Object?>['synced'],
      orderBy: 'created_at ASC',
    );
    return Future.wait(rows.map((row) async {
      final itemRows = await db.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: <Object?>[row['id']],
      );
      return Sale.fromMap(
        Map<String, dynamic>.from(row),
        itemRows
            .map((item) => SaleItem.fromMap(Map<String, dynamic>.from(item)))
            .toList(),
      );
    }));
  }

  Future<void> markSalesSynced(List<String> saleIds) async {
    final db = await _databaseService.database;
    final batch = db.batch();
    for (final id in saleIds) {
      batch.update(
        'sales',
        <String, Object?>{'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    }
    batch.delete('sync_queue');
    await batch.commit(noResult: true);
  }

  Future<DailySalesReport> loadTodayReport() async {
    final db = await _databaseService.database;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final summary = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) AS total_transactions, 
        COALESCE(SUM(subtotal), 0) AS total_subtotal,
        COALESCE(SUM(tax), 0) AS total_tax,
        COALESCE(SUM(total), 0) AS total_revenue
      FROM sales
      WHERE substr(created_at, 1, 10) = ?
      ''',
      <Object?>[today],
    );
    final topProducts = await db.rawQuery(
      '''
      SELECT product_name, SUM(quantity) AS quantity_sold, SUM(line_total) AS revenue
      FROM sale_items
      WHERE sale_id IN (SELECT id FROM sales WHERE substr(created_at, 1, 10) = ?)
      GROUP BY product_name
      ORDER BY quantity_sold DESC
      LIMIT 5
      ''',
      <Object?>[today],
    );
    return DailySalesReport(
      totalSubtotal: (summary.first['total_subtotal'] as num? ?? 0).toDouble(),
      totalTax: (summary.first['total_tax'] as num? ?? 0).toDouble(),
      totalRevenue: (summary.first['total_revenue'] as num? ?? 0).toDouble(),
      totalTransactions: (summary.first['total_transactions'] as num? ?? 0).toInt(),
      topProducts: topProducts,
    );
  }

  Future<String> exportBackup() async {
    final db = await _databaseService.database;
    return _fileService.exportBackup(db);
  }

  Future<bool> restoreBackup() async {
    final db = await _databaseService.database;
    final data = await _fileService.pickBackup();
    if (data == null) {
      return false;
    }

    await db.transaction((txn) async {
      for (final table in <String>[
        'products',
        'users',
        'sales',
        'sale_items',
        'settings',
        'sync_queue',
      ]) {
        await txn.delete(table);
        final rows = data[table] as List<dynamic>? ?? <dynamic>[];
        for (final row in rows) {
          await txn.insert(table, row as Map<String, Object?>);
        }
      }
    });
    return true;
  }
}
