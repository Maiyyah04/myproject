import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../../core/constants/app_constants.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    late final String path;
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      path = 'mobile_pos_web.db';
    } else {
      final directory = await getApplicationDocumentsDirectory();
      path = p.join(directory.path, 'mobile_pos.db');
    }
    _database = await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    await _seedDefaults(_database!);
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        barcode TEXT NOT NULL UNIQUE,
        price REAL NOT NULL,
        stock_quantity INTEGER NOT NULL,
        category TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        username TEXT NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        last_login_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sales(
        id TEXT PRIMARY KEY,
        cashier_id TEXT NOT NULL,
        cashier_name TEXT NOT NULL,
        subtotal REAL NOT NULL,
        tax REAL NOT NULL,
        total REAL NOT NULL,
        cash_received REAL NOT NULL,
        change_given REAL NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE sale_items(
        id TEXT PRIMARY KEY,
        sale_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        line_total REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue(
        id TEXT PRIMARY KEY,
        entity TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE users ADD COLUMN username TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN password TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN last_login_at TEXT');
      await db.update(
        'users',
        <String, Object?>{
          'username': 'admin',
          'password': 'admin123',
        },
        where: 'role = ?',
        whereArgs: <Object?>['admin'],
      );
      await db.update(
        'users',
        <String, Object?>{
          'username': 'saleh',
          'password': 'saleh123',
        },
        where: 'role = ?',
        whereArgs: <Object?>['cashier'],
      );
    }
  }

  Future<void> _seedDefaults(Database db) async {
    final users = await db.query('users', limit: 1);
    if (users.isEmpty) {
      await db.insert('users', <String, Object?>{
        'id': 'admin-1',
        'name': 'Admin',
        'username': 'admin',
        'password': 'admin123',
        'role': 'admin',
        'is_active': 1,
        'last_login_at': '',
      });
      await db.insert('users', <String, Object?>{
        'id': 'cashier-1',
        'name': 'Cashier Saleh',
        'username': 'saleh',
        'password': 'saleh123',
        'role': 'cashier',
        'is_active': 1,
        'last_login_at': '',
      });
    }

    final settings = await db.query('settings', limit: 1);
    if (settings.isEmpty) {
      await db.insert('settings', <String, Object?>{
        'key': 'tax_rate',
        'value': AppConstants.defaultTaxRate.toString(),
      });
      await db.insert('settings', <String, Object?>{
        'key': 'dark_mode',
        'value': 'false',
      });
      await db.insert('settings', <String, Object?>{
        'key': 'printer_name',
        'value': '',
      });
      await db.insert('settings', <String, Object?>{
        'key': 'last_sync_at',
        'value': '',
      });
      await db.insert('settings', <String, Object?>{
        'key': 'supermarket_name',
        'value': AppConstants.supermarketName,
      });
      await db.insert('settings', <String, Object?>{
        'key': 'supermarket_address',
        'value': AppConstants.supermarketAddress,
      });
      await db.insert('settings', <String, Object?>{
        'key': 'supermarket_phone',
        'value': AppConstants.supermarketPhone,
      });
      await db.insert('settings', <String, Object?>{
        'key': 'supermarket_tin',
        'value': AppConstants.supermarketTin,
      });
      await db.insert('settings', <String, Object?>{
        'key': 'supermarket_vrn',
        'value': AppConstants.supermarketVrn,
      });
      await db.insert('settings', <String, Object?>{
        'key': 'terminal_name',
        'value': AppConstants.terminalName,
      });
      await db.insert('settings', <String, Object?>{
        'key': 'supermarket_slogan',
        'value': AppConstants.supermarketSlogan,
      });
    }

    final products = await db.query('products', limit: 1);
    if (products.isEmpty) {
      final raw = await rootBundle.loadString('assets/data/sample_products.json');
      final decoded = jsonDecode(raw) as List<dynamic>;
      final batch = db.batch();
      for (final entry in decoded) {
        batch.insert('products', entry as Map<String, dynamic>);
      }
      await batch.commit(noResult: true);
    }
  }
}
