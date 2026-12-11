import '../../../core/database/database_helper.dart';
import '../models/production_model.dart';

class ProductionRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<ProductionModel>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('productions', orderBy: 'date DESC, id DESC');
    return maps.map((e) => ProductionModel.fromMap(e)).toList();
  }

  Future<int> insert(ProductionModel item) async {
    final db = await _dbHelper.database;
    return await db.insert('productions', item.toMap());
  }

  Future<int> update(ProductionModel item) async {
    final db = await _dbHelper.database;
    return await db.update(
      'productions',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('productions', where: 'id = ?', whereArgs: [id]);
  }
}