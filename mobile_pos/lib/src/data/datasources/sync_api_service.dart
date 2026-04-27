import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../models/product.dart';
import '../models/sale.dart';

class SyncApiService {
  Future<void> pushSales(List<Sale> sales) async {
    final uri = Uri.parse('${AppConstants.syncBaseUrl}/sync/sales');
    await http.post(
      uri,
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
  }

  Future<List<Product>> pullProducts() async {
    final uri = Uri.parse('${AppConstants.syncBaseUrl}/products');
    final response = await http.get(uri);
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Product.fromMap(item as Map<String, dynamic>))
        .toList();
  }
}
