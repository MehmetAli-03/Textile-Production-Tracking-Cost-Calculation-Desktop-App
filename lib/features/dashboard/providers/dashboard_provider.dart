import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../payments/providers/payment_provider.dart';
import '../../production/providers/production_provider.dart';
import '../../yarn/models/yarn_transaction_model.dart';
import '../../yarn/providers/yarn_provider.dart';

class MonthlyChartData {
  final String monthLabel; // Örn: Ara '26
  final String fullMonthTitle; // Örn: Aralık 2026
  final double totalFee; // Toplam Ücret
  final double collected; // Tahsil Edilen
  final int totalQuantity; // O ay üretilen toplam adet

  MonthlyChartData({
    required this.monthLabel,
    required this.fullMonthTitle,
    required this.totalFee,
    required this.collected,
    required this.totalQuantity,
  });

  double get netDifference => totalFee - collected;

  double get collectionRate =>
      totalFee > 0 ? (collected / totalFee) * 100 : 0;
}

class ActivityItem {
  final String title;
  final String subtitle;
  final DateTime date;
  final String type; // 'production', 'payment', 'yarn'

  ActivityItem({
    required this.title,
    required this.subtitle,
    required this.date,
    required this.type,
  });
}

class DashboardSummary {
  final double totalFee;
  final double totalCollected;
  final double remainingMoney;
  final double incomingYarnKg;
  final double usedYarnKg;
  final double returnedYarnKg;
  final double remainingYarnStock;
  final List<MonthlyChartData> monthlyChart;
  final List<ActivityItem> recentActivities;

  DashboardSummary({
    required this.totalFee,
    required this.totalCollected,
    required this.remainingMoney,
    required this.incomingYarnKg,
    required this.usedYarnKg,
    required this.returnedYarnKg,
    required this.remainingYarnStock,
    required this.monthlyChart,
    required this.recentActivities,
  });
}

final dashboardSummaryProvider = Provider<DashboardSummary>((ref) {
  final productions = ref.watch(productionProvider).value ?? [];
  final payments = ref.watch(paymentProvider).value ?? [];
  final yarnTx = ref.watch(yarnProvider).value ?? [];

  final totalFee = productions.fold<double>(0, (sum, p) => sum + p.totalAmount);
  final totalCollected = payments.fold<double>(0, (sum, p) => sum + p.amount);
  final remainingMoney = totalFee - totalCollected;

  final incomingYarnKg = yarnTx
      .where((e) => e.type == YarnTransactionType.incoming)
      .fold<double>(0, (sum, e) => sum + e.kg);
  final returnedYarnKg = yarnTx
      .where((e) => e.type == YarnTransactionType.returned)
      .fold<double>(0, (sum, e) => sum + e.kg);
  final usedYarnKg = productions.fold<double>(0, (sum, p) => sum + p.yarnKg);
  final remainingYarnStock = incomingYarnKg - (usedYarnKg + returnedYarnKg);

  const shortMonths = [
    '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
    'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'
  ];
  const fullMonths = [
    '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
  ];

  final now = DateTime.now();
  final List<MonthlyChartData> chartData = [];

  for (int i = 5; i >= 0; i--) {
    final target = DateTime(now.year, now.month - i, 1);
    final shortYear = target.year.toString().substring(2);

    final monthProductions = productions
        .where((p) => p.date.year == target.year && p.date.month == target.month);

    final monthlyFee =
    monthProductions.fold<double>(0, (s, p) => s + p.totalAmount);
    final monthlyQty =
    monthProductions.fold<int>(0, (s, p) => s + p.quantity);

    final monthlyCol = payments
        .where((p) => p.date.year == target.year && p.date.month == target.month)
        .fold<double>(0, (s, p) => s + p.amount);

    chartData.add(MonthlyChartData(
      monthLabel: "${shortMonths[target.month]} '$shortYear",
      fullMonthTitle: '${fullMonths[target.month]} ${target.year}',
      totalFee: monthlyFee,
      collected: monthlyCol,
      totalQuantity: monthlyQty,
    ));
  }

  final List<ActivityItem> activities = [
    ...productions.map((p) => ActivityItem(
      title: 'Model ${p.modelCode} — ${AppFormatters.integer(p.quantity)} Adet',
      subtitle: '+${AppFormatters.currency(p.totalAmount)}',
      date: p.date,
      type: 'production',
    )),
    ...payments.map((p) => ActivityItem(
      title: 'Tahsilat (${p.paymentType})',
      subtitle: '+${AppFormatters.currency(p.amount)}',
      date: p.date,
      type: 'payment',
    )),
    ...yarnTx.map((y) => ActivityItem(
      title: y.type == YarnTransactionType.incoming
          ? 'Gelen İplik Girişi'
          : 'İade İplik Çıkışı',
      subtitle: AppFormatters.kg(y.kg),
      date: y.date,
      type: 'yarn',
    )),
  ];

  activities.sort((a, b) => b.date.compareTo(a.date));

  return DashboardSummary(
    totalFee: totalFee,
    totalCollected: totalCollected,
    remainingMoney: remainingMoney,
    incomingYarnKg: incomingYarnKg,
    usedYarnKg: usedYarnKg,
    returnedYarnKg: returnedYarnKg,
    remainingYarnStock: remainingYarnStock,
    monthlyChart: chartData,
    recentActivities: activities.take(7).toList(),
  );
});