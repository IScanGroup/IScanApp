import '../database/database_helper.dart';
import '../models/product.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';


class BarcodeScannerService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

   Future<void> debugDatabase() async {
    final db = await _dbHelper.database;
    final allProducts = await db.query('products');
    print('📊 TOTAL PRODUCTS IN DATABASE: ${allProducts.length}');
    
    for (final product in allProducts) {
      print('🔍 ${product['name']} - Barcode: "${product['barcode']}"');
    }
  }

  // Check if product exists and get stock info
  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await _dbHelper.database;

    // ADD THIS DEBUG
    print('🎯 Searching for barcode: "$barcode"');

    final maps = await db.query(
      'products',
      where: 'barcode = ? AND is_active = 1',
      whereArgs: [barcode],
    );
    // ADD THIS DEBUG
    print('📊 Found ${maps.length} products');

    if (maps.isNotEmpty) {
      return Product.fromMap(maps.first);
    }
    return null;
  }

  // Create a new sale with isConfirmed = 0
  Future<Sale> createNewSale() async {
    final db = await _dbHelper.database;
    final saleId = await db.insert('sales', {
      'is_completed': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
    
    return Sale(
      id: saleId,
      isCompleted: false,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  // Add sale item to the sale
  Future<SaleItem> addSaleItem({
    required int saleId,
    required Product product,
    required int quantity,
  }) async {
    final db = await _dbHelper.database;
    final unitPrice = product.price;
    final subtotal = unitPrice * quantity;
    
    final itemId = await db.insert('sale_items', {
      'sale_id': saleId,
      'product_id': product.id,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    });
    
    return SaleItem(
      id: itemId,
      saleId: saleId,
      product: product,
      quantity: quantity,
      unitPrice: unitPrice,
      subtotal: subtotal,
    );
  }

  // Confirm sale and update product quantities
  Future<bool> confirmSale(Sale sale) async {
    final db = await _dbHelper.database;
    
    print('🔍 === CONFIRM SALE DEBUG START ===');
    print('📦 Sale ID to confirm: ${sale.id}');
    print('📦 Number of items: ${sale.items.length}');
    print('📦 Total items quantity: ${sale.items.fold(0, (sum, item) => sum + item.quantity)}');
    print('💰 Total amount: ${sale.items.fold(0.0, (sum, item) => sum + item.subtotal)}');
    
    try {
      await db.transaction((txn) async {
        // Update sale to completed
        print('🔄 Updating sale to completed...');
        final updateResult = await txn.update(
          'sales',
          {'is_completed': 1},
          where: 'id = ?',
          whereArgs: [sale.id],
        );
        print('✅ Sale update result: $updateResult rows affected');
        
        // Update product quantities
        print('🔄 Updating product quantities...');
        for (final item in sale.items) {
          print('   📦 Processing: ${item.product.name} x${item.quantity}');
          
          // Get current stock quantity
          final productMaps = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [item.product.id],
          );
          
          if (productMaps.isNotEmpty) {
            final currentStock = productMaps.first['stock_quantity'] as int;
            final newStock = currentStock - item.quantity;
            
            print('   📊 Current stock: $currentStock, New stock: $newStock');
            
            final updateProductResult = await txn.update(
              'products',
              {'stock_quantity': newStock},
              where: 'id = ?',
              whereArgs: [item.product.id],
            );
            print('   ✅ Product update result: $updateProductResult rows affected');
          } else {
            print('   ❌ Product not found: ${item.product.id}');
          }
        }
      });
      
      print('🎉 Sale confirmed successfully!');
      return true;
    } catch (e) {
      print('❌ Error confirming sale: $e');
      print('📋 Stack trace: ${e.toString()}');
      return false;
    } finally {
      print('🔍 === CONFIRM SALE DEBUG END ===');
    }
  }

  // Add method to check all sales in database
  Future<void> debugAllSales() async {
    final db = await _dbHelper.database;
    
    print('🔍 === ALL SALES DEBUG ===');
    final allSales = await db.query('sales', orderBy: 'id DESC');
    print('📊 Total sales in database: ${allSales.length}');
    
    for (final sale in allSales) {
      print('   🛒 Sale ID: ${sale['id']} | Completed: ${sale['is_completed'] == 1} | Created: ${sale['created_at']}');
      
      // Get sale items for this sale
      final saleItems = await db.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [sale['id']],
      );
      print('   📦 Items count: ${saleItems.length}');
      
      for (final item in saleItems) {
        final product = await db.query(
          'products',
          where: 'id = ?',
          whereArgs: [item['product_id']],
        );
        final productName = product.isNotEmpty ? product.first['name'] : 'Unknown';
        print('     - $productName x${item['quantity']} = ₱${item['subtotal']}');
      }
    }
    print('🔍 === ALL SALES DEBUG END ===');
  }

  // Update sale item quantity
  Future<SaleItem> updateSaleItemQuantity({
    required SaleItem saleItem,
    required int newQuantity,
  }) async {
    final db = await _dbHelper.database;
    final subtotal = saleItem.unitPrice * newQuantity;
    
    await db.update(
      'sale_items',
      {
        'quantity': newQuantity,
        'subtotal': subtotal,
      },
      where: 'id = ?',
      whereArgs: [saleItem.id],
    );
    
    return SaleItem(
      id: saleItem.id,
      saleId: saleItem.saleId,
      product: saleItem.product,
      quantity: newQuantity,
      unitPrice: saleItem.unitPrice,
      subtotal: subtotal,
    );
  }

  // Delete sale item
  Future<bool> deleteSaleItem(SaleItem saleItem) async {
    final db = await _dbHelper.database;
    final result = await db.delete(
      'sale_items',
      where: 'id = ?',
      whereArgs: [saleItem.id],
    );
    return result > 0;
  }

  // Get sale items for a specific sale
  Future<List<SaleItem>> getSaleItems(int saleId) async {
    final db = await _dbHelper.database;
    
    final maps = await db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    
    final saleItems = <SaleItem>[];
    
    for (final map in maps) {
      // Get product details for each sale item
      final productMaps = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [map['product_id']],
      );
      
      if (productMaps.isNotEmpty) {
        final product = Product.fromMap(productMaps.first);
        saleItems.add(SaleItem.fromMap(map, product));
      }
    }
    
    return saleItems;
  }

  // Get active sale (with is_completed = 0)
  Future<Sale?> getActiveSale() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'sales',
      where: 'is_completed = 0',
      orderBy: 'created_at DESC',
      limit: 1,
    );
    
    if (maps.isNotEmpty) {
      final sale = Sale.fromMap(maps.first);
      // Load sale items
      final items = await getSaleItems(sale.id!);
      return Sale(
        id: sale.id,
        isCompleted: sale.isCompleted,
        createdAt: sale.createdAt,
        items: items,
      );
    }
    return null;
  }

  // Resume existing active sale or create new one
  Future<Sale> initializeSale() async {
    final activeSale = await getActiveSale();
    if (activeSale != null) {
      return activeSale;
    }
    return await createNewSale();
  }
}

