import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/excel_export_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_export_service.dart';
import '../../../shared/widgets/kpi_card.dart';
import '../../../shared/widgets/side_drawer.dart';
import '../models/production_model.dart';
import '../providers/production_provider.dart';

enum DateFilterOption { thisWeek, thisMonth, lastMonth, all, custom }

class ProductionScreen extends ConsumerStatefulWidget {
  const ProductionScreen({super.key});

  @override
  ConsumerState<ProductionScreen> createState() => _ProductionScreenState();
}

class _ProductionScreenState extends ConsumerState<ProductionScreen> {
  DateFilterOption _selectedFilter = DateFilterOption.all;
  DateTimeRange? _customRange;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProductionModel> _applyFilters(List<ProductionModel> list) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return list.where((item) {
      if (_searchQuery.isNotEmpty &&
          !item.modelCode.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }

      final itemDate = DateTime(item.date.year, item.date.month, item.date.day);

      switch (_selectedFilter) {
        case DateFilterOption.thisWeek:
          final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
          return !itemDate.isBefore(startOfWeek);
        case DateFilterOption.thisMonth:
          return itemDate.year == now.year && itemDate.month == now.month;
        case DateFilterOption.lastMonth:
          final lastMonth = DateTime(now.year, now.month - 1, 1);
          return itemDate.year == lastMonth.year &&
              itemDate.month == lastMonth.month;
        case DateFilterOption.custom:
          if (_customRange == null) return true;
          final start = DateTime(_customRange!.start.year,
              _customRange!.start.month, _customRange!.start.day);
          final end = DateTime(_customRange!.end.year, _customRange!.end.month,
              _customRange!.end.day);
          return !itemDate.isBefore(start) && !itemDate.isAfter(end);
        case DateFilterOption.all:
          return true;
      }
    }).toList();
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: _customRange,
      builder: (context, child) {
        return Theme(
          data: AppTheme.lightTheme,
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _customRange = picked;
        _selectedFilter = DateFilterOption.custom;
      });
    }
  }

  void _openProductionDrawer({ProductionModel? existing}) {
    showAppSideDrawer(
      context: context,
      title: existing == null ? 'Yeni Üretim Ekle' : 'Üretim Kaydını Düzenle',
      child: _ProductionForm(existing: existing),
    );
  }

  Future<void> _confirmDelete(ProductionModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kaydı Sil'),
        content: Text(
          '${AppFormatters.date(item.date)} tarihli Model ${item.modelCode} kaydını silmek istediğinize emin misiniz?',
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
      await ref.read(productionProvider.notifier).deleteProduction(item.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncProductions = ref.watch(productionProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: asyncProductions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Hata: $err')),
        data: (allItems) {
          final filtered = _applyFilters(allItems);

          final totalQty = filtered.fold<int>(0, (s, e) => s + e.quantity);
          final totalYarn = filtered.fold<double>(0, (s, e) => s + e.yarnKg);
          final totalFee =
          filtered.fold<double>(0, (s, e) => s + e.totalAmount);

          return Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Üst Başlık ve Aksiyon Butonları
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Haftalık Üretim Takibi',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Model bazlı üretim kayıtları, dakika hesaplamaları ve dökümler',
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
                            await PdfExportService.exportProductionPdf(
                              productions: filtered,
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
                          label: const Text('PDF Listesi'),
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
                            await ExcelExportService.exportProductionExcel(
                              productions: filtered,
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
                          onPressed: () => _openProductionDrawer(),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Yeni Üretim Ekle'),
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

                // Filtreli Özet Kartları
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        title: 'Filtreli Toplam Adet',
                        value: '${AppFormatters.integer(totalQty)} Adet',
                        icon: Icons.layers_rounded,
                        accentColor: AppTheme.primaryNavy,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: KpiCard(
                        title: 'Harcanan İplik',
                        value: AppFormatters.kg(totalYarn),
                        icon: Icons.line_weight_rounded,
                        accentColor: AppTheme.amberWarning,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: KpiCard(
                        title: 'Filtreli Toplam Ücret',
                        value: AppFormatters.currency(totalFee),
                        icon: Icons.payments_rounded,
                        isHighlighted: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Filtre & Model Arama Barı
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Row(
                    children: [
                      _FilterChipButton(
                        label: 'Tümü',
                        isSelected: _selectedFilter == DateFilterOption.all,
                        onTap: () => setState(
                                () => _selectedFilter = DateFilterOption.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Bu Hafta',
                        isSelected:
                        _selectedFilter == DateFilterOption.thisWeek,
                        onTap: () => setState(
                                () => _selectedFilter = DateFilterOption.thisWeek),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Bu Ay',
                        isSelected:
                        _selectedFilter == DateFilterOption.thisMonth,
                        onTap: () => setState(
                                () => _selectedFilter = DateFilterOption.thisMonth),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Geçen Ay',
                        isSelected:
                        _selectedFilter == DateFilterOption.lastMonth,
                        onTap: () => setState(
                                () => _selectedFilter = DateFilterOption.lastMonth),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _pickCustomRange,
                        icon: const Icon(Icons.date_range_rounded, size: 16),
                        label: Text(
                          _selectedFilter == DateFilterOption.custom &&
                              _customRange != null
                              ? '${AppFormatters.date(_customRange!.start)} - ${AppFormatters.date(_customRange!.end)}'
                              : 'Tarih Aralığı Seç',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                          _selectedFilter == DateFilterOption.custom
                              ? AppTheme.primaryNavy
                              : AppTheme.textMuted,
                          side: BorderSide(
                            color: _selectedFilter == DateFilterOption.custom
                                ? AppTheme.primaryNavy
                                : AppTheme.borderLight,
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 240,
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          decoration: InputDecoration(
                            hintText: 'Model No ara...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                size: 18, color: AppTheme.textMuted),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                                : null,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Ana Veri Tablosu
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
                        'Gösterilecek üretim kaydı bulunamadı.',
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
                          columnSpacing: 24,
                          columns: const [
                            DataColumn(label: Text('No')),
                            DataColumn(label: Text('Tarih')),
                            DataColumn(label: Text('Model')),
                            DataColumn(label: Text('Adet'), numeric: true),
                            DataColumn(
                                label: Text('Dakika'), numeric: true),
                            DataColumn(
                                label: Text('Dakika Ücreti'),
                                numeric: true),
                            DataColumn(
                                label: Text('İplik KG'), numeric: true),
                            DataColumn(
                                label: Text('Toplam Ücret'),
                                numeric: true),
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
                                DataCell(Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryNavy
                                        .withValues(alpha: 0.08),
                                    borderRadius:
                                    BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.modelCode,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primaryNavy,
                                    ),
                                  ),
                                )),
                                DataCell(Text(
                                  AppFormatters.integer(item.quantity),
                                  style: AppTheme.tabularNumberStyle,
                                )),
                                DataCell(Text(
                                  AppFormatters.number(item.minutes),
                                  style: AppTheme.tabularNumberStyle,
                                )),
                                DataCell(Text(
                                  AppFormatters.currency(
                                      item.minutePrice),
                                  style: AppTheme.tabularNumberStyle,
                                )),
                                DataCell(Text(
                                  AppFormatters.kg(item.yarnKg),
                                  style: AppTheme.tabularNumberStyle,
                                )),
                                DataCell(Text(
                                  AppFormatters.currency(
                                      item.totalAmount),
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
                                      onPressed: () =>
                                          _openProductionDrawer(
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

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryNavy : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppTheme.textDark,
          ),
        ),
      ),
    );
  }
}

class _ProductionForm extends ConsumerStatefulWidget {
  final ProductionModel? existing;

  const _ProductionForm({this.existing});

  @override
  ConsumerState<_ProductionForm> createState() => _ProductionFormState();
}

class _ProductionFormState extends ConsumerState<_ProductionForm> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _selectedDate;
  late TextEditingController _modelController;
  late TextEditingController _qtyController;
  late TextEditingController _minController;
  late TextEditingController _priceController;
  late TextEditingController _yarnController;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedDate = e?.date ?? DateTime.now();
    _modelController = TextEditingController(text: e?.modelCode ?? '');
    _qtyController =
        TextEditingController(text: e != null ? e.quantity.toString() : '');
    _minController =
        TextEditingController(text: e != null ? e.minutes.toString() : '');
    _priceController =
        TextEditingController(text: e != null ? e.minutePrice.toString() : '');
    _yarnController =
        TextEditingController(text: e != null ? e.yarnKg.toString() : '');
  }

  @override
  void dispose() {
    _modelController.dispose();
    _qtyController.dispose();
    _minController.dispose();
    _priceController.dispose();
    _yarnController.dispose();
    super.dispose();
  }

  double get _liveTotal {
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final min =
        double.tryParse(_minController.text.trim().replaceAll(',', '.')) ?? 0;
    final price =
        double.tryParse(_priceController.text.trim().replaceAll(',', '.')) ?? 0;
    return qty * min * price;
  }

  void _onModelChanged(String code) {
    if (widget.existing != null) return;
    final last =
    ref.read(productionProvider.notifier).findLastByModelCode(code);
    if (last != null) {
      if (_minController.text.isEmpty) {
        _minController.text = last.minutes.toString();
      }
      if (_priceController.text.isEmpty) {
        _priceController.text = last.minutePrice.toString();
      }
      setState(() {});
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final item = ProductionModel(
      id: widget.existing?.id,
      date: _selectedDate,
      modelCode: _modelController.text.trim(),
      quantity: int.parse(_qtyController.text.trim()),
      minutes: double.parse(_minController.text.trim().replaceAll(',', '.')),
      minutePrice:
      double.parse(_priceController.text.trim().replaceAll(',', '.')),
      yarnKg: double.parse(_yarnController.text.trim().replaceAll(',', '.')),
    );

    final notifier = ref.read(productionProvider.notifier);
    if (widget.existing == null) {
      await notifier.addProduction(item);
    } else {
      await notifier.updateProduction(item);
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
          const Text('Tarih', style: TextStyle(fontWeight: FontWeight.w600)),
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
          const Text('Model No', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _modelController,
            onChanged: _onModelChanged,
            decoration: const InputDecoration(hintText: 'Örn: 1002'),
            validator: (v) =>
            (v == null || v.trim().isEmpty) ? 'Model no zorunludur' : null,
          ),
          const SizedBox(height: 16),
          const Text('Adet', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _qtyController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Örn: 700'),
            validator: (v) => (v == null || int.tryParse(v) == null)
                ? 'Geçerli bir adet girin'
                : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Dakika',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _minController,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: 'Örn: 48'),
                      validator: (v) => (v == null ||
                          double.tryParse(v.replaceAll(',', '.')) == null)
                          ? 'Geçersiz'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Dakika Ücreti (₺)',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _priceController,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: 'Örn: 1.25'),
                      validator: (v) => (v == null ||
                          double.tryParse(v.replaceAll(',', '.')) == null)
                          ? 'Geçersiz'
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Harcanan İplik (KG)',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _yarnController,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: 'Örn: 270.8'),
            validator: (v) => (v == null ||
                double.tryParse(v.replaceAll(',', '.')) == null)
                ? 'Geçerli bir KG girin'
                : null,
          ),
          const SizedBox(height: 24),

          // Canlı Toplam Ücret Önizleme Kutusu
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.emeraldGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: AppTheme.emeraldGreen.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Hesaplanan Ücret:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  AppFormatters.currency(_liveTotal),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emeraldGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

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