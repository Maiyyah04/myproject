import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../datasources/database_service.dart';
import '../datasources/file_service.dart';
import '../models/product.dart';

class ProductRepository {
  ProductRepository(this._databaseService, this._fileService);

  final DatabaseService _databaseService;
  final FileService _fileService;
  final Uuid _uuid = const Uuid();

  Future<List<Product>> getProducts({String query = ''}) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'products',
      where: query.isEmpty
          ? 'is_deleted = 0'
          : 'is_deleted = 0 AND (name LIKE ? OR barcode LIKE ?)',
      whereArgs: query.isEmpty ? null : <Object?>['%$query%', '%$query%'],
      orderBy: 'name ASC',
      limit: 200,
    );
    return rows
        .map((row) => Product.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<Product?> findByBarcode(String barcode) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'products',
      where: 'barcode = ? AND is_deleted = 0',
      whereArgs: <Object?>[barcode],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Product.fromMap(Map<String, dynamic>.from(rows.first));
  }

  Future<void> saveProduct(Product product) async {
    final db = await _databaseService.database;
    await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteProduct(String id) async {
    final db = await _databaseService.database;
    await db.update(
      'products',
      <String, Object?>{
        'is_deleted': 1,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> importCsv() async {
    final db = await _databaseService.database;
    final rows = await _fileService.pickCsvProducts();
    if (rows.isEmpty) {
      return;
    }
    final batch = db.batch();
    for (final row in rows) {
      final productRow = <String, dynamic>{...row};
      productRow['id'] =
          row['id']?.toString().isNotEmpty == true ? row['id'] : _uuid.v4();
      batch.insert('products', productRow, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> replaceAll(List<Product> products) async {
    final db = await _databaseService.database;
    final batch = db.batch();
    for (final product in products) {
      batch.insert(
        'products',
        product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }
}
