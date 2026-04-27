class Product {
  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    required this.stockQuantity,
    required this.category,
    required this.updatedAt,
    this.isDeleted = false,
  });

  final String id;
  final String name;
  final String barcode;
  final double price;
  final int stockQuantity;
  final String category;
  final String updatedAt;
  final bool isDeleted;

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    double? price,
    int? stockQuantity,
    String? category,
    String? updatedAt,
    bool? isDeleted,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      price: price ?? this.price,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      category: category ?? this.category,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'barcode': barcode,
      'price': price,
      'stock_quantity': stockQuantity,
      'category': category,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      barcode: map['barcode'] as String,
      price: (map['price'] as num).toDouble(),
      stockQuantity: map['stock_quantity'] as int,
      category: map['category'] as String,
      updatedAt: map['updated_at'] as String,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }
}
