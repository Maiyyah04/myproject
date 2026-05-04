import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/app_user.dart';
import '../models/product.dart';
import '../models/sale.dart';

class SyncApiService {
  Uri _uri(String path) => Uri.parse('${AppConstants.apiBaseUrl}$path');

  Future<AppUser?> login(String username, String password) async {
    final response = await http.post(
      _uri('/login/'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(
        <String, dynamic>{
          'username': username,
          'password': password,
        },
      ),
    );
    if (response.statusCode == 401 || response.statusCode == 404) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Login request failed: ${response.statusCode}';
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        message = (decoded['detail'] ?? message).toString();
      } catch (_) {}
      throw Exception(message);
    }
    return AppUser.fromMap(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> pushSales(List<Sale> sales) async {
    final response = await http.post(
      _uri('/sync/sales/'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(
        sales.map((sale) {
          return <String, dynamic>{
            ...sale.toMap(),
            'items': sale.items.map((item) => item.toMap()).toList(),
          };
        }).toList(),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Sales sync failed: ${response.statusCode}');
    }
  }

  Future<List<Product>> pullProducts() async {
    final response = await http.get(_uri('/products/'));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Product sync failed: ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Product.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> upsertProduct(Product product) async {
    final response = await http.post(
      _uri('/products/'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(product.toMap()),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Product save failed: ${response.statusCode}');
    }
  }

  Future<void> deleteProduct(String id) async {
    final response = await http.post(
      _uri('/products/'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(
        <String, dynamic>{
          'id': id,
          'name': '',
          'barcode': 'deleted-$id',
          'price': 0,
          'stock_quantity': 0,
          'category': 'Deleted',
          'updated_at': DateTime.now().toIso8601String(),
          'is_deleted': 1,
        },
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Product delete failed: ${response.statusCode}');
    }
  }

  Future<AppSettings?> pullSettings() async {
    final response = await http.get(_uri('/settings/'));
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Settings sync failed: ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return AppSettings(
      taxRate: double.tryParse('${data['tax_rate'] ?? ''}') ?? AppConstants.defaultTaxRate,
      darkMode: '${data['dark_mode'] ?? 'false'}'.toLowerCase() == 'true',
      bluetoothPrinterName: (data['printer_name'] ?? '').toString().isEmpty
          ? null
          : data['printer_name'].toString(),
      lastSyncAt: (data['last_sync_at'] ?? '').toString().isEmpty
          ? null
          : data['last_sync_at'].toString(),
      supermarketName:
          (data['supermarket_name'] ?? AppConstants.supermarketName).toString(),
      supermarketAddress:
          (data['supermarket_address'] ?? AppConstants.supermarketAddress)
              .toString(),
      supermarketPhone:
          (data['supermarket_phone'] ?? AppConstants.supermarketPhone).toString(),
      supermarketTin:
          (data['supermarket_tin'] ?? AppConstants.supermarketTin).toString(),
      supermarketVrn:
          (data['supermarket_vrn'] ?? AppConstants.supermarketVrn).toString(),
      terminalName:
          (data['terminal_name'] ?? AppConstants.terminalName).toString(),
      supermarketSlogan:
          (data['supermarket_slogan'] ?? AppConstants.supermarketSlogan)
              .toString(),
    );
  }

  Future<void> pushSettings(AppSettings settings) async {
    final response = await http.post(
      _uri('/settings/'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(
        <String, dynamic>{
          'tax_rate': settings.taxRate.toString(),
          'dark_mode': settings.darkMode.toString(),
          'printer_name': settings.bluetoothPrinterName ?? '',
          'last_sync_at': settings.lastSyncAt ?? '',
          'supermarket_name': settings.supermarketName,
          'supermarket_address': settings.supermarketAddress,
          'supermarket_phone': settings.supermarketPhone,
          'supermarket_tin': settings.supermarketTin,
          'supermarket_vrn': settings.supermarketVrn,
          'terminal_name': settings.terminalName,
          'supermarket_slogan': settings.supermarketSlogan,
        },
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Settings save failed: ${response.statusCode}');
    }
  }
}
