import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../services/product_service.dart';
import '../services/sale_service.dart';

class SeedData {
  static Future<void> seedDatabase() async {
    final productService = ProductService();
    final saleService = SaleService();
    final saleItemService = SaleItemService();

    final existingProducts = await productService.getAll();
    if (existingProducts.isNotEmpty) {
      return;
    }

    final products = [
      Product(
        name: 'Coca-Cola 330ml',
        barcode: '5449000000996',
        description: 'Refreshing cola drink',
        price: 1.50,
        stockQuantity: 100,
        icon: Icons.local_bar,
      ),
      Product(
        name: 'Pepsi 330ml',
        barcode: '012000001741',
        description: 'Cola soft drink',
        price: 1.45,
        stockQuantity: 85,
        icon: Icons.local_cafe,
      ),
      Product(
        name: 'Lay\'s Chips Original 150g',
        barcode: '028400000192',
        description: 'Classic potato chips',
        price: 2.99,
        stockQuantity: 60,
        icon: Icons.fastfood,
      ),
      Product(
        name: 'Oreo Cookies 154g',
        barcode: '044000032302',
        description: 'Chocolate sandwich cookies',
        price: 3.49,
        stockQuantity: 45,
        icon: Icons.cake,
      ),
      Product(
        name: 'KitKat 4 Finger 45g',
        barcode: '5000159484213',
        description: 'Chocolate wafer bar',
        price: 1.25,
        stockQuantity: 120,
        icon: Icons.free_breakfast,
      ),
      Product(
        name: 'Red Bull 250ml',
        barcode: '9002490100070',
        description: 'Energy drink',
        price: 2.75,
        stockQuantity: 75,
        icon: Icons.local_drink,
      ),
      Product(
        name: 'Pringles Original 165g',
        barcode: '038000845512',
        description: 'Stackable potato crisps',
        price: 3.99,
        stockQuantity: 50,
        icon: Icons.fastfood,
      ),
      Product(
        name: 'Snickers Bar 50g',
        barcode: '5000159461122',
        description: 'Chocolate peanut bar',
        price: 1.50,
        stockQuantity: 90,
        icon: Icons.free_breakfast,
      ),
      Product(
        name: 'Mountain Dew 330ml',
        barcode: '012000000317',
        description: 'Citrus soft drink',
        price: 1.55,
        stockQuantity: 80,
        icon: Icons.local_bar,
      ),
      Product(
        name: 'Doritos Nacho Cheese 150g',
        barcode: '028400000284',
        description: 'Tortilla chips',
        price: 3.25,
        stockQuantity: 55,
        icon: Icons.fastfood,
      ),
      Product(
        name: 'Mars Bar 51g',
        barcode: '5000159302128',
        description: 'Chocolate caramel bar',
        price: 1.40,
        stockQuantity: 95,
        icon: Icons.free_breakfast,
      ),
      Product(
        name: 'Sprite 330ml',
        barcode: '5449000000989',
        description: 'Lemon-lime soda',
        price: 1.45,
        stockQuantity: 70,
        icon: Icons.local_bar,
      ),
      Product(
        name: 'M&M\'s Peanut 45g',
        barcode: '040000000167',
        description: 'Peanut chocolate candies',
        price: 1.75,
        stockQuantity: 100,
        icon: Icons.bubble_chart,
      ),
      Product(
        name: 'Cheetos Crunchy 150g',
        barcode: '028400000635',
        description: 'Cheese flavored snacks',
        price: 3.15,
        stockQuantity: 65,
        icon: Icons.fastfood,
      ),
      Product(
        name: 'Twix Bar 50g',
        barcode: '5000159302135',
        description: 'Cookie caramel chocolate bar',
        price: 1.60,
        stockQuantity: 85,
        icon: Icons.free_breakfast,
      ),
      Product(
        name: 'Fanta Orange 330ml',
        barcode: '5449000000972',
        description: 'Orange flavored soda',
        price: 1.40,
        stockQuantity: 75,
        icon: Icons.local_bar,
      ),
      Product(
        name: 'Ruffles Original 150g',
        barcode: '028400000628',
        description: 'Ridged potato chips',
        price: 3.10,
        stockQuantity: 50,
        icon: Icons.fastfood,
      ),
      Product(
        name: 'Milky Way Bar 58g',
        barcode: '5000159302111',
        description: 'Chocolate nougat bar',
        price: 1.35,
        stockQuantity: 80,
        icon: Icons.free_breakfast,
      ),
      Product(
        name: 'Dr Pepper 330ml',
        barcode: '078000001907',
        description: 'Unique blend soda',
        price: 1.50,
        stockQuantity: 60,
        icon: Icons.local_bar,
      ),
      Product(
        name: 'Skittles Original 45g',
        barcode: '022000012166',
        description: 'Fruit flavored candies',
        price: 1.55,
        stockQuantity: 110,
        icon: Icons.bubble_chart,
      ),
      Product(
        name: 'Tiger Vanilla 45g',
        barcode: '7622300743000',
        description: 'Energy Biscuit',
        price: 10.00,
        stockQuantity: 110,
        icon: Icons.bubble_chart,
      ),
    ];

    final createdProducts = <Product>[];
    for (var product in products) {
      final id = await productService.create(product);
      createdProducts.add(Product(
        id: id,
        name: product.name,
        barcode: product.barcode,
        description: product.description,
        price: product.price,
        stockQuantity: product.stockQuantity,
        icon: product.icon,
      ));
    }

    final salesData = [
      {
        'items': [
          {'productIndex': 0, 'quantity': 2},
          {'productIndex': 2, 'quantity': 1},
          {'productIndex': 4, 'quantity': 3},
        ]
      },
      {
        'items': [
          {'productIndex': 1, 'quantity': 1},
          {'productIndex': 5, 'quantity': 2},
        ]
      },
      {
        'items': [
          {'productIndex': 3, 'quantity': 2},
          {'productIndex': 7, 'quantity': 1},
          {'productIndex': 9, 'quantity': 1},
          {'productIndex': 12, 'quantity': 2},
        ]
      },
      {
        'items': [
          {'productIndex': 6, 'quantity': 1},
          {'productIndex': 11, 'quantity': 3},
        ]
      },
      {
        'items': [
          {'productIndex': 8, 'quantity': 2},
          {'productIndex': 13, 'quantity': 1},
          {'productIndex': 16, 'quantity': 1},
        ]
      },
      {
        'items': [
          {'productIndex': 10, 'quantity': 4},
          {'productIndex': 14, 'quantity': 2},
          {'productIndex': 19, 'quantity': 3},
        ]
      },
      {
        'items': [
          {'productIndex': 15, 'quantity': 2},
          {'productIndex': 17, 'quantity': 1},
        ]
      },
      {
        'items': [
          {'productIndex': 0, 'quantity': 1},
          {'productIndex': 4, 'quantity': 2},
          {'productIndex': 7, 'quantity': 2},
        ]
      },
      {
        'items': [
          {'productIndex': 2, 'quantity': 2},
          {'productIndex': 6, 'quantity': 1},
          {'productIndex': 12, 'quantity': 1},
          {'productIndex': 18, 'quantity': 2},
        ]
      },
      {
        'items': [
          {'productIndex': 1, 'quantity': 3},
          {'productIndex': 3, 'quantity': 1},
          {'productIndex': 5, 'quantity': 1},
        ]
      },
    ];

    for (var saleData in salesData) {
      final saleId = await saleService.create(Sale(isCompleted: true));
      
      for (var itemData in saleData['items'] as List) {
        final productIndex = itemData['productIndex'] as int;
        final quantity = itemData['quantity'] as int;
        final product = createdProducts[productIndex];
        final unitPrice = product.price;
        final subtotal = unitPrice * quantity;

        await saleItemService.create(
          SaleItem(
            saleId: saleId,
            product: product,
            quantity: quantity,
            unitPrice: unitPrice,
            subtotal: subtotal,
          ),
        );

        final currentProduct = await productService.getById(product.id!);
        if (currentProduct != null) {
          await productService.updateStock(
            product.id!,
            currentProduct.stockQuantity - quantity,
          );
        }
      }
    }
  }
}
