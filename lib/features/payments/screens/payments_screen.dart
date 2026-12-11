import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/excel_export_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_export_service.dart';
import '../../../shared/widgets/kpi_card.dart';
import '../../../shared/widgets/side_drawer.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/payment_model.dart';
import '../providers/payment_provider.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  String _selectedTypeFilter = 'Tümü';
  DateTimeRange? _customRange;

  List<PaymentModel> _applyFilters(List<PaymentModel> list) {
    return list.where((item) {
      if (_selectedTypeFilter != 'Tümü' &&
          item.paymentType != _selectedTypeFilter) {
        return false;
      }
      if (_customRange != null) {
        final d = DateTime(item.date.year, item.date.month, item.date.day);
        final start = DateTime(_customRange!.start.year,
            _customRange!.start.month, _customRange!.start.day);
        final end = DateTime(_customRange!.end.year, _customRange!.end.month,
            _customRange!.end.day);
        if (d.isBefore(start) || d.isAfter(end)) return false;
      }
      return true;
    }).toList();
  }

  void _openPaymentDrawer({PaymentModel? existing}) {
    showAppSideDrawer(
      context: context,
      title: existing == null ? 'Yeni Tahsilat Ekle' : 'Tahsilat Düzenle',
      child: _PaymentForm(existing: existing),
    );
  }

  Future<void> _confirmDelete(PaymentModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tahsilatı Sil'),
        content: Text(
          '${AppFormatters.date(item.date)} tarihli ${AppFormatters.currency(item.amount)} tutarındaki kaydı silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && item.id != null) {
      await ref.read(paymentProvider.notifier).deletePayment(item.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncPayments = ref.watch(paymentProvider);
    final summary = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: asyncPayments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Hata: $err')),
        data: (allPayments) {
          final filtered = _applyFilters(allPayments);

          return Padding(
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
                          'Para Takibi & Ekstre',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Alınan ödemeler, kalan para bakiyesi ve hesap ekstresi',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final savedPath =
                            await PdfExportService.exportPaymentsPdf(
                              payments: filtered,
                              totalFee: summary.totalFee,
                              totalCollected: summary.totalCollected,
                              remainingMoney: summary.remainingMoney,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                Text('PDF dosyası kaydedildi: $savedPath'),
                                backgroundColor: AppTheme.emeraldGreen,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.picture_as_pdf_outlined,
                              size: 18),
                          label: const Text('PDF Özet'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textDark,
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderLight),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final savedPath =
                            await ExcelExportService.exportPaymentsExcel(
                              payments: filtered,
                              totalFee: summary.totalFee,
                              totalCollected: summary.totalCollected,
                              remainingMoney: summary.remainingMoney,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                Text('Excel dosyası kaydedildi: $savedPath'),
                                backgroundColor: AppTheme.emeraldGreen,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.table_view_rounded, size: 18),
                          label: const Text('Excel'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textDark,
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderLight),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: () => _openPaymentDrawer(),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Tahsilat Ekle'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryNavy,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3 Finansal Özet Kartı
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
                        icon: Icons.check_circle_outline_rounded,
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
                  ],
                ),
                const SizedBox(height: 20),

                // Filtre Çubuğu
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Row(
                    children: [
                      for (final type in ['Tümü', 'Havale/EFT', 'Nakit', 'Çek'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedTypeFilter = type),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: _selectedTypeFilter == type
                                    ? AppTheme.primaryNavy
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                type,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedTypeFilter == type
                                      ? Colors.white
                                      : AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                            initialDateRange: _customRange,
                          );
                          if (picked != null) {
                            setState(() => _customRange = picked);
                          }
                        },
                        icon: const Icon(Icons.date_range_rounded, size: 16),
                        label: Text(
                          _customRange != null
                              ? '${AppFormatters.date(_customRange!.start)} - ${AppFormatters.date(_customRange!.end)}'
                              : 'Tarih Aralığı Seç',
                        ),
                      ),
                      if (_customRange != null)
                        IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _customRange = null),
                          tooltip: 'Tarih filtresini temizle',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Tahsilatlar Tablosu
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: filtered.isEmpty
                        ? const Center(
                      child: Text(
                        'Henüz tahsilat kaydı bulunmuyor.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    )
                        : ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SingleChildScrollView(
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                              const Color(0xFFF1F5F9)),
                          headingTextStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                            fontSize: 13,
                          ),
                          dataRowMinHeight: 52,
                          dataRowMaxHeight: 56,
                          columns: const [
                            DataColumn(label: Text('No')),
                            DataColumn(label: Text('Ödeme Tarihi')),
                            DataColumn(label: Text('Ödeme Türü')),
                            DataColumn(label: Text('Açıklama')),
                            DataColumn(
                                label: Text('Tutar'), numeric: true),
                            DataColumn(label: Text('İşlem')),
                          ],
                          rows: List.generate(filtered.length, (index) {
                            final item = filtered[index];
                            return DataRow(
                              cells: [
                                DataCell(Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textMuted,
                                  ),
                                )),
                                DataCell(Text(
                                    AppFormatters.date(item.date))),
                                DataCell(_PaymentTypeBadge(
                                    type: item.paymentType)),
                                DataCell(Text(
                                  item.description.isEmpty
                                      ? '—'
                                      : item.description,
                                  style: const TextStyle(
                                      color: AppTheme.textMuted),
                                )),
                                DataCell(Text(
                                  AppFormatters.currency(item.amount),
                                  style: AppTheme.tabularNumberStyle
                                      .copyWith(
                                    color: AppTheme.emeraldGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )),
                                DataCell(Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 19,
                                          color: AppTheme.accentIndigo),
                                      tooltip: 'Düzenle',
                                      onPressed: () => _openPaymentDrawer(
                                          existing: item),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 19,
                                          color: AppTheme.dangerRed),
                                      tooltip: 'Sil',
                                      onPressed: () =>
                                          _confirmDelete(item),
                                    ),
                                  ],
                                )),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PaymentTypeBadge extends StatelessWidget {
  final String type;

  const _PaymentTypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    if (type == 'Nakit') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF15803D);
    } else if (type == 'Çek') {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFB45309);
    } else {
      bg = const Color(0xFFDBEAFE);
      fg = const Color(0xFF1D4ED8);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _PaymentForm extends ConsumerStatefulWidget {
  final PaymentModel? existing;

  const _PaymentForm({this.existing});

  @override
  ConsumerState<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends ConsumerState<_PaymentForm> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _selectedDate;
  late String _paymentType;
  late TextEditingController _amountController;
  late TextEditingController _descController;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedDate = e?.date ?? DateTime.now();
    _paymentType = e?.paymentType ?? 'Havale/EFT';
    _amountController =
        TextEditingController(text: e != null ? e.amount.toString() : '');
    _descController = TextEditingController(text: e?.description ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final item = PaymentModel(
      id: widget.existing?.id,
      date: _selectedDate,
      paymentType: _paymentType,
      description: _descController.text.trim(),
      amount: double.parse(_amountController.text.trim().replaceAll(',', '.')),
    );

    final notifier = ref.read(paymentProvider.notifier);
    if (widget.existing == null) {
      await notifier.addPayment(item);
    } else {
      await notifier.updatePayment(item);
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ödeme Tarihi',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null) setState(() => _selectedDate = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.borderLight),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(AppFormatters.date(_selectedDate)),
                  const Icon(Icons.calendar_today_rounded,
                      size: 16, color: AppTheme.textMuted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Ödeme Türü',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _paymentType,
            items: const [
              DropdownMenuItem(value: 'Havale/EFT', child: Text('Havale/EFT')),
              DropdownMenuItem(value: 'Nakit', child: Text('Nakit')),
              DropdownMenuItem(value: 'Çek', child: Text('Çek')),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _paymentType = val);
            },
          ),
          const SizedBox(height: 16),
          const Text('Alınan Tutar (₺)',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _amountController,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: 'Örn: 40000'),
            validator: (v) => (v == null ||
                double.tryParse(v.replaceAll(',', '.')) == null)
                ? 'Geçerli bir tutar girin'
                : null,
          ),
          const SizedBox(height: 16),
          const Text('Açıklama (Opsiyonel)',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _descController,
            maxLines: 2,
            decoration:
            const InputDecoration(hintText: 'Örn: Temmuz 2. hafta mahsubu'),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('İptal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryNavy,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Kaydet'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}