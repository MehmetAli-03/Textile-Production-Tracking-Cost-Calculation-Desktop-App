import '../../../core/database/database_helper.dart';
import '../models/payment_model.dart';

class PaymentRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<PaymentModel>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('payments', orderBy: 'date DESC, id DESC');
    return maps.map((e) => PaymentModel.fromMap(e)).toList();
  }

  Future<int> insert(PaymentModel item) async {
    final db = await _dbHelper.database;
    return await db.insert('payments', item.toMap());
  }

  Future<int> update(PaymentModel item) async {
    final db = await _dbHelper.database;
    return await db.update(
      'payments',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('payments', where: 'id = ?', whereArgs: [id]);
  }
}