import 'package:iscan/models/sale_item.dart';
import 'package:iscan/models/product.dart';

class Sale {
  final int? id;
  final bool isCompleted;
  final String? createdAt;
  final List<SaleItem> items;

  Sale({
    this.id,
    this.isCompleted = false,
    this.createdAt,
    this.items = const [],
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'id': id,
      'is_completed': isCompleted ? 1 : 0,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt;
    }
    return map;
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      isCompleted: map['is_completed'] == 1,
      createdAt: map['created_at'] as String?,
      items: (map['items'] as List<dynamic>?)
              ?.map((item) => SaleItem.fromMap(item as Map<String, dynamic>, item['product'] as Product))
              .toList() ??
          [],
    );
  }
}
