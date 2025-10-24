import 'package:iscan/models/product.dart';

class SaleItem {
  final int? id;
  final int saleId;
  final Product product;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  SaleItem({
    this.id,
    required this.saleId,
    required this.product,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'product_id': product.id,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map, Product product) {
    return SaleItem(
      id: map['id'] as int?,
      saleId: map['sale_id'] as int,
      product: product,
      quantity: map['quantity'] as int,
      unitPrice: map['unit_price'] as double,
      subtotal: map['subtotal'] as double,
    );
  }
}
