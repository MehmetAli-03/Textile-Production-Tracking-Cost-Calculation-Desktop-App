import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/payment_model.dart';
import '../repositories/payment_repository.dart';

final paymentRepositoryProvider = Provider((ref) => PaymentRepository());

class PaymentNotifier extends AsyncNotifier<List<PaymentModel>> {
  @override
  Future<List<PaymentModel>> build() async {
    return ref.read(paymentRepositoryProvider).getAll();
  }

  Future<void> addPayment(PaymentModel item) async {
    await ref.read(paymentRepositoryProvider).insert(item);
    ref.invalidateSelf();
  }

  Future<void> updatePayment(PaymentModel item) async {
    await ref.read(paymentRepositoryProvider).update(item);
    ref.invalidateSelf();
  }

  Future<void> deletePayment(int id) async {
    await ref.read(paymentRepositoryProvider).delete(id);
    ref.invalidateSelf();
  }
}

final paymentProvider =
AsyncNotifierProvider<PaymentNotifier, List<PaymentModel>>(
  PaymentNotifier.new,
);