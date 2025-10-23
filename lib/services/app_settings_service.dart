import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/app_settings.dart';

class AppSettingsService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> create(AppSettings settings) async {
    final db = await _dbHelper.database;
    return await db.insert('app_settings', settings.toMap());
  }

  Future<AppSettings?> getSettings() async {
    final db = await _dbHelper.database;
    final maps = await db.query('app_settings', limit: 1);
    
    if (maps.isNotEmpty) {
      return AppSettings.fromMap(maps.first);
    }
    return null;
  }

  Future<int> update(AppSettings settings) async {
    final db = await _dbHelper.database;
    return await db.update(
      'app_settings',
      {
        'store_name': settings.storeName,
        'is_initialized': settings.isInitialized ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [settings.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'app_settings',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
