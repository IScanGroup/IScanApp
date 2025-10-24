import 'package:flutter/material.dart';
import 'dart:typed_data';

class Product {
  final int? id;
  final String name;
  final String barcode;
  final String? description;
  final double price;
  final int stockQuantity;
  final Uint8List? productImage;
  final bool isActive;
  final String? createdAt;
  final IconData? icon;

  Product({
    this.id,
    required this.name,
    required this.barcode,
    this.description,
    required this.price,
    this.stockQuantity = 0,
    this.productImage,
    this.isActive = true,
    this.createdAt,
    this.icon,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'description': description,
      'price': price,
      'stock_quantity': stockQuantity,
      'product_image': productImage,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      barcode: map['barcode'] as String,
      description: map['description'] as String?,
      price: map['price'] as double,
      stockQuantity: map['stock_quantity'] as int? ?? 0,
      productImage: map['product_image'] as Uint8List?,
      isActive: map['is_active'] == 1,
      createdAt: map['created_at'] as String?,
    );
  }
}
