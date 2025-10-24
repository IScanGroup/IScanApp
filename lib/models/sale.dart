import 'package:iscan/models/sale_item.dart';
import 'package:iscan/models/product.dart';

class Sale {
  final int? id;
  final String? createdAt;
  final List<SaleItem> items;

  Sale({
    this.id,
    this.createdAt,
    this.items = const [],
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'id': id,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt;
    }
    return map;
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      items: (map['items'] as List<dynamic>?)
              ?.map((item) => SaleItem.fromMap(item as Map<String, dynamic>, item['product'] as Product))
              .toList() ??
          [],
    );
  }
}
