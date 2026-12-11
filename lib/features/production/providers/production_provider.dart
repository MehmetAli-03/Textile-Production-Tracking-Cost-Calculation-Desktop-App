import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/production_model.dart';
import '../repositories/production_repository.dart';

final productionRepositoryProvider = Provider((ref) => ProductionRepository());

class ProductionNotifier extends AsyncNotifier<List<ProductionModel>> {
  @override
  Future<List<ProductionModel>> build() async {
    return ref.read(productionRepositoryProvider).getAll();
  }

  Future<void> addProduction(ProductionModel item) async {
    await ref.read(productionRepositoryProvider).insert(item);
    ref.invalidateSelf();
  }

  Future<void> updateProduction(ProductionModel item) async {
    await ref.read(productionRepositoryProvider).update(item);
    ref.invalidateSelf();
  }

  Future<void> deleteProduction(int id) async {
    await ref.read(productionRepositoryProvider).delete(id);
    ref.invalidateSelf();
  }

  // Model hafızası: Aynı model tekrar geldiğinde son dakika ve birim fiyatı getirir
  ProductionModel? findLastByModelCode(String code) {
    final list = state.value ?? [];
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final item in list) {
      if (item.modelCode.trim().toLowerCase() == normalized) {
        return item;
      }
    }
    return null;
  }
}

final productionProvider =
AsyncNotifierProvider<ProductionNotifier, List<ProductionModel>>(
  ProductionNotifier.new,
);