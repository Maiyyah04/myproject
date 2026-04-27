import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/app_user.dart';
import '../models/product.dart';
import '../models/sale.dart';

class SyncApiService {
  Uri _uri(String path) => Uri.parse('${AppConstants.apiBaseUrl}$path');

  Future<AppUser?> login(String pin) async {
    final response = await http.post(
      _uri('/login/'),
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'pin': pin}),
    );
    if (response.statusCode == 401 || response.statusCode == 404) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Login request failed: ${response.statusCode}');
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
    );
  }
}
