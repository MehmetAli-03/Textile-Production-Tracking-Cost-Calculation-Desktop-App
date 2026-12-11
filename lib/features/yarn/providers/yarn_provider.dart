import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/yarn_transaction_model.dart';
import '../repositories/yarn_repository.dart';

final yarnRepositoryProvider = Provider((ref) => YarnRepository());

class YarnNotifier extends AsyncNotifier<List<YarnTransactionModel>> {
  @override
  Future<List<YarnTransactionModel>> build() async {
    return ref.read(yarnRepositoryProvider).getAll();
  }

  Future<void> addTransaction(YarnTransactionModel item) async {
    await ref.read(yarnRepositoryProvider).insert(item);
    ref.invalidateSelf();
  }

  Future<void> updateTransaction(YarnTransactionModel item) async {
    await ref.read(yarnRepositoryProvider).update(item);
    ref.invalidateSelf();
  }

  Future<void> deleteTransaction(int id) async {
    await ref.read(yarnRepositoryProvider).delete(id);
    ref.invalidateSelf();
  }
}

final yarnProvider =
AsyncNotifierProvider<YarnNotifier, List<YarnTransactionModel>>(
  YarnNotifier.new,
);