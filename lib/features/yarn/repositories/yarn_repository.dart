import '../../../core/database/database_helper.dart';
import '../models/yarn_transaction_model.dart';

class YarnRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<YarnTransactionModel>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('yarn_transactions', orderBy: 'date DESC, id DESC');
    return maps.map((e) => YarnTransactionModel.fromMap(e)).toList();
  }

  Future<int> insert(YarnTransactionModel item) async {
    final db = await _dbHelper.database;
    return await db.insert('yarn_transactions', item.toMap());
  }

  Future<int> update(YarnTransactionModel item) async {
    final db = await _dbHelper.database;
    return await db.update(
      'yarn_transactions',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('yarn_transactions', where: 'id = ?', whereArgs: [id]);
  }
}