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
      Product(
        name: 'Topps Sarap 390g',
        barcode: '4800434001132',
        description: 'Combo',
        price: 120.00,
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

    // Seed sales for the last 7 days
    final now = DateTime.now();
    final random = ValueNotifier(DateTime.now().millisecondsSinceEpoch);
    final numDays = 7;
    final salesPerDay = 4;
    final itemsPerSale = 3;
    final productCount = createdProducts.length;
    for (int dayOffset = 0; dayOffset < numDays; dayOffset++) {
      final day = now.subtract(Duration(days: dayOffset));
      for (int saleNum = 0; saleNum < salesPerDay; saleNum++) {
        // Randomize sale time within the day
        final saleTime = day.add(Duration(hours: 8 + saleNum * 2, minutes: saleNum * 7));
        // Create sale with custom createdAt
        final sale = Sale(isCompleted: true, createdAt: saleTime.toIso8601String());
        final saleId = await saleService.create(sale);
        // Pick 3 random products for this sale
        final usedIndexes = <int>{};
        for (int itemNum = 0; itemNum < itemsPerSale; itemNum++) {
          int productIndex;
          do {
            productIndex = (random.value + dayOffset + saleNum + itemNum) % productCount;
            random.value += 13;
          } while (usedIndexes.contains(productIndex));
          usedIndexes.add(productIndex);
          final product = createdProducts[productIndex];
          final quantity = 1 + ((random.value + itemNum) % 3); // 1-3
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
}
