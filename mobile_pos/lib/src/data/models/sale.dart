import 'sale_item.dart';

class Sale {
  const Sale({
    required this.id,
    required this.cashierId,
    required this.cashierName,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.cashReceived,
    required this.changeGiven,
    required this.createdAt,
    required this.items,
    this.syncStatus = 'pending',
  });

  final String id;
  final String cashierId;
  final String cashierName;
  final double subtotal;
  final double tax;
  final double total;
  final double cashReceived;
  final double changeGiven;
  final String createdAt;
  final List<SaleItem> items;
  final String syncStatus;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'cashier_id': cashierId,
      'cashier_name': cashierName,
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'cash_received': cashReceived,
      'change_given': changeGiven,
      'created_at': createdAt,
      'sync_status': syncStatus,
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map, List<SaleItem> items) {
    return Sale(
      id: map['id'] as String,
      cashierId: map['cashier_id'] as String,
      cashierName: map['cashier_name'] as String,
      subtotal: (map['subtotal'] as num).toDouble(),
      tax: (map['tax'] as num).toDouble(),
      total: (map['total'] as num).toDouble(),
      cashReceived: (map['cash_received'] as num).toDouble(),
      changeGiven: (map['change_given'] as num).toDouble(),
      createdAt: map['created_at'] as String,
      syncStatus: map['sync_status'] as String? ?? 'pending',
      items: items,
    );
  }
}
