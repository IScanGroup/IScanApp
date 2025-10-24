import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class SaleService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> create(Sale sale) async {
    final db = await _dbHelper.database;
    return await db.insert('sales', sale.toMap());
  }

  Future<Sale?> getById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [id],
    );
    
    if (maps.isNotEmpty) {
      return Sale.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Sale>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('sales', orderBy: 'created_at DESC');
    return maps.map((map) => Sale.fromMap(map)).toList();
  }

  Future<int> update(Sale sale) async {
    final db = await _dbHelper.database;
    return await db.update(
      'sales',
      sale.toMap(),
      where: 'id = ?',
      whereArgs: [sale.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'sales',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

class SaleItemService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> create(SaleItem saleItem) async {
    final db = await _dbHelper.database;
    return await db.insert('sale_items', saleItem.toMap());
  }

  Future<List<SaleItem>> getBySaleId(int saleId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );

    final productService = ProductService();
    final List<SaleItem> saleItems = [];

    for (final map in maps) {
      final product = await productService.getById(map['product_id'] as int);
      if (product != null) {
        saleItems.add(SaleItem.fromMap(map, product));
      }
    }
    return saleItems;
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'sale_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteBySaleId(int saleId) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
  }
}
