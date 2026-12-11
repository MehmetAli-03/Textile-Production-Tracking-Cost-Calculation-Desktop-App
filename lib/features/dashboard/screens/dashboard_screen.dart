import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/kpi_card.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst Başlık
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Genel Bakış',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'KLK Production anlık ücret, tahsilat ve iplik stoku özeti',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 16, color: AppTheme.textMuted),
                      const SizedBox(width: 8),
                      Text(
                        AppFormatters.date(DateTime.now()),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 4 Büyük KPI Kartı
            Row(
              children: [
                Expanded(
                  child: KpiCard(
                    title: 'Toplam Ücret',
                    value: AppFormatters.currency(summary.totalFee),
                    icon: Icons.trending_up_rounded,
                    accentColor: AppTheme.primaryNavy,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: KpiCard(
                    title: 'Tahsil Edilen',
                    value: AppFormatters.currency(summary.totalCollected),
                    icon: Icons.payments_rounded,
                    accentColor: AppTheme.accentIndigo,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: KpiCard(
                    title: 'Kalan Para',
                    value: AppFormatters.currency(summary.remainingMoney),
                    icon: Icons.account_balance_wallet_rounded,
                    isHighlighted: true,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: KpiCard(
                    title: 'Atölye İplik Stoğu',
                    value: AppFormatters.kg(summary.remainingYarnStock),
                    icon: Icons.inventory_2_rounded,
                    accentColor: AppTheme.amberWarning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Orta Alan: İnteraktif Grafik Kartı + Son İşlemler Akışı
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: _InteractiveMonthlyChartCard(
                    data: summary.monthlyChart,
                  ),
                ),
                const SizedBox(width: 20),

                // Sağ: Son İşlemler Akışı
                Expanded(
                  flex: 4,
                  child: Container(
                    height: 465,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Son İşlemler Akışı',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: summary.recentActivities.isEmpty
                              ? const Center(
                            child: Text(
                              'Henüz kayıt bulunmuyor.\nSol menüden üretim veya tahsilat ekleyebilirsiniz.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          )
                              : ListView.separated(
                            itemCount: summary.recentActivities.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 18,
                              color: AppTheme.borderLight,
                            ),
                            itemBuilder: (context, index) {
                              final item = summary.recentActivities[index];
                              return _ActivityRow(item: item);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InteractiveMonthlyChartCard extends StatefulWidget {
  final List<MonthlyChartData> data;

  const _InteractiveMonthlyChartCard({required this.data});

  @override
  State<_InteractiveMonthlyChartCard> createState() =>
      _InteractiveMonthlyChartCardState();
}

class _InteractiveMonthlyChartCardState
    extends State<_InteractiveMonthlyChartCard> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    // Varsayılan olarak en güncel ayı (Aralık 2026) seç
    _selectedIndex = widget.data.isNotEmpty ? widget.data.length - 1 : 0;
  }

  @override
  void didUpdateWidget(covariant _InteractiveMonthlyChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex >= widget.data.length && widget.data.isNotEmpty) {
      _selectedIndex = widget.data.length - 1;
    }
  }

  String _formatAxisLabel(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M ₺';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K ₺';
    }
    return '${value.toStringAsFixed(0)} ₺';
  }

  @override
  Widget build(BuildContext context) {
    final selectedMonth =
    widget.data.isNotEmpty ? widget.data[_selectedIndex] : null;

    double maxVal = 0;
    for (final d in widget.data) {
      if (d.totalFee > maxVal) maxVal = d.totalFee;
      if (d.collected > maxVal) maxVal = d.collected;
    }
    maxVal = maxVal == 0 ? 50000 : maxVal * 1.2;

    return Container(
      height: 465,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst Başlık ve Açıklama
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aylık Toplam Ücret ve Tahsilat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Detayını görmek istediğiniz ayın sütununa tıklayabilirsiniz',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _LegendDot(
                      color: AppTheme.primaryNavy, label: 'Toplam Ücret'),
                  const SizedBox(width: 16),
                  _LegendDot(
                      color: AppTheme.emeraldGreen, label: 'Tahsilat'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Çubuk Grafik
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxVal,
                barTouchData: BarTouchData(
                  touchCallback: (FlTouchEvent event, barTouchResponse) {
                    if (event is FlTapUpEvent &&
                        barTouchResponse != null &&
                        barTouchResponse.spot != null) {
                      final tappedIndex =
                          barTouchResponse.spot!.touchedBarGroupIndex;
                      if (tappedIndex >= 0 &&
                          tappedIndex < widget.data.length) {
                        setState(() => _selectedIndex = tappedIndex);
                      }
                    }
                  },
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppTheme.primaryNavy,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final label = rodIndex == 0 ? 'Toplam Ücret' : 'Tahsilat';
                      return BarTooltipItem(
                        '$label\n${AppFormatters.currency(rod.toY)}',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 62,
                      getTitlesWidget: (value, meta) {
                        if (value == 0 || value == meta.max) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          _formatAxisLabel(value),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= widget.data.length) {
                          return const SizedBox.shrink();
                        }
                        final isSelected = idx == _selectedIndex;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedIndex = idx),
                          child: Container(
                            margin: const EdgeInsets.only(top: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.primaryNavy
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.data[idx].monthLabel,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.textDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppTheme.borderLight,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(widget.data.length, (i) {
                  final isSelected = i == _selectedIndex;
                  return BarChartGroupData(
                    x: i,
                    barsSpace: 6,
                    barRods: [
                      BarChartRodData(
                        toY: widget.data[i].totalFee,
                        color: isSelected
                            ? AppTheme.primaryNavy
                            : AppTheme.primaryNavy.withValues(alpha: 0.45),
                        width: 16,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: widget.data[i].collected,
                        color: isSelected
                            ? AppTheme.emeraldGreen
                            : AppTheme.emeraldGreen.withValues(alpha: 0.45),
                        width: 16,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),

          // Alt Seçili Ay Finansal Özet Şeridi
          if (selectedMonth != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Row(
                children: [
                  // Ay Başlığı ve Üretilen Adet
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.emeraldGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${selectedMonth.fullMonthTitle} Özeti',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${AppFormatters.integer(selectedMonth.totalQuantity)} Adet Üretim',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Ay Ücreti
                  Expanded(
                    flex: 3,
                    child: _MiniMetric(
                      label: 'Ay Ücreti',
                      value: AppFormatters.currency(selectedMonth.totalFee),
                      valueColor: AppTheme.primaryNavy,
                    ),
                  ),

                  // Ay Tahsilatı
                  Expanded(
                    flex: 3,
                    child: _MiniMetric(
                      label: 'Ay Tahsilatı',
                      value: AppFormatters.currency(selectedMonth.collected),
                      valueColor: AppTheme.emeraldGreen,
                    ),
                  ),

                  // Ay Net Kalan / Fark
                  Expanded(
                    flex: 3,
                    child: _MiniMetric(
                      label: selectedMonth.netDifference >= 0
                          ? 'Ay Kalan Bakiye'
                          : 'Fazla Tahsilat',
                      value: AppFormatters.currency(
                          selectedMonth.netDifference.abs()),
                      valueColor: selectedMonth.netDifference > 0
                          ? AppTheme.amberWarning
                          : AppTheme.emeraldGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.textMuted,
          ),
        ),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final ActivityItem item;

  const _ActivityRow({required this.item});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    switch (item.type) {
      case 'production':
        icon = Icons.precision_manufacturing_rounded;
        color = AppTheme.primaryNavy;
        break;
      case 'payment':
        icon = Icons.payments_rounded;
        color = AppTheme.emeraldGreen;
        break;
      default:
        icon = Icons.swap_horiz_rounded;
        color = AppTheme.amberWarning;
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                AppFormatters.date(item.date),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
        Text(
          item.subtitle,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: color,
          ),
        ),
      ],
    );
  }
}