import '../database/database_helper.dart';
import '../models/auth.dart';

class AuthService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> create(Auth auth) async {
    final db = await _dbHelper.database;
    return await db.insert('auth', auth.toMap());
  }

  Future<Auth?> getAuth() async {
    final db = await _dbHelper.database;
    final maps = await db.query('auth', limit: 1);

    if (maps.isNotEmpty) {
      return Auth.fromMap(maps.first);
    }
    return null;
  }

  Future<int> update(Auth auth) async {
    final db = await _dbHelper.database;
    return await db.update(
      'auth',
      {
        'password_hash': auth.passwordHash,
        'security_question': auth.securityQuestion,
        'security_answer_hash': auth.securityAnswerHash,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [auth.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('auth', where: 'id = ?', whereArgs: [id]);
  }
}
