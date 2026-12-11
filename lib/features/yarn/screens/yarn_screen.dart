import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/excel_export_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_export_service.dart';
import '../../../shared/widgets/kpi_card.dart';
import '../../../shared/widgets/side_drawer.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/yarn_transaction_model.dart';
import '../providers/yarn_provider.dart';

class YarnScreen extends ConsumerStatefulWidget {
  const YarnScreen({super.key});

  @override
  ConsumerState<YarnScreen> createState() => _YarnScreenState();
}

class _YarnScreenState extends ConsumerState<YarnScreen> {
  String _filterType = 'Tümü';

  void _openYarnDrawer({
    required YarnTransactionType defaultType,
    YarnTransactionModel? existing,
  }) {
    showAppSideDrawer(
      context: context,
      title: existing != null
          ? 'İplik Hareketi Düzenle'
          : (defaultType == YarnTransactionType.incoming
          ? 'Gelen İplik Ekle'
          : 'İade İplik Ekle'),
      child: _YarnForm(defaultType: defaultType, existing: existing),
    );
  }

  Future<void> _confirmDelete(YarnTransactionModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İplik Kaydını Sil'),
        content: Text(
          '${AppFormatters.date(item.date)} tarihli ${item.color.isNotEmpty ? "${item.color} renk " : ""}${AppFormatters.kg(item.kg)} kaydını silmek istediğinize emin misiniz?',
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
      await ref.read(yarnProvider.notifier).deleteTransaction(item.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncYarn = ref.watch(yarnProvider);
    final summary = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: asyncYarn.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Hata: $err')),
        data: (allItems) {
          final filtered = allItems.where((item) {
            if (_filterType == 'Gelen İplik') {
              return item.type == YarnTransactionType.incoming;
            }
            if (_filterType == 'İade İplik') {
              return item.type == YarnTransactionType.returned;
            }
            return true;
          }).toList();

          return Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Üst Başlık ve Butonlar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'İplik Hareketleri',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Gelen iplik, üretimde kullanılan iplik ve iade stok takibi',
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
                            await PdfExportService.exportYarnPdf(
                              transactions: filtered,
                              usedYarnKg: summary.usedYarnKg,
                              remainingYarnStock: summary.remainingYarnStock,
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
                                horizontal: 14, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final savedPath =
                            await ExcelExportService.exportYarnExcel(
                              transactions: filtered,
                              usedYarnKg: summary.usedYarnKg,
                              remainingYarnStock: summary.remainingYarnStock,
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
                                horizontal: 14, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () => _openYarnDrawer(
                              defaultType: YarnTransactionType.returned),
                          icon: const Icon(Icons.assignment_return_outlined,
                              size: 18, color: AppTheme.amberWarning),
                          label: const Text('İade İplik Ekle'),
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
                          onPressed: () => _openYarnDrawer(
                              defaultType: YarnTransactionType.incoming),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Gelen İplik Ekle'),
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

                // 4 İplik Özet Kartı
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        title: 'Gelen İplik',
                        value: AppFormatters.kg(summary.incomingYarnKg),
                        icon: Icons.south_west_rounded,
                        accentColor: AppTheme.primaryNavy,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: KpiCard(
                        title: 'Üretimde Kullanılan',
                        value: AppFormatters.kg(summary.usedYarnKg),
                        icon: Icons.precision_manufacturing_rounded,
                        accentColor: AppTheme.accentIndigo,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: KpiCard(
                        title: 'İade İplik',
                        value: AppFormatters.kg(summary.returnedYarnKg),
                        icon: Icons.north_east_rounded,
                        accentColor: AppTheme.amberWarning,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: KpiCard(
                        title: 'Kalan İplik Stoğu',
                        value: AppFormatters.kg(summary.remainingYarnStock),
                        icon: Icons.inventory_2_rounded,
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
                      for (final label in ['Tümü', 'Gelen İplik', 'İade İplik'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () => setState(() => _filterType = label),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: _filterType == label
                                    ? AppTheme.primaryNavy
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _filterType == label
                                      ? Colors.white
                                      : AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // İplik Tablosu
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
                        'Henüz iplik hareketi kaydı bulunmuyor.',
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
                            DataColumn(label: Text('Tarih')),
                            DataColumn(label: Text('İşlem Türü')),
                            DataColumn(label: Text('İplik Rengi')),
                            DataColumn(
                                label: Text('Miktar (KG)'),
                                numeric: true),
                            DataColumn(label: Text('İşlem')),
                          ],
                          rows: List.generate(filtered.length, (index) {
                            final item = filtered[index];
                            final isIncoming = item.type ==
                                YarnTransactionType.incoming;
                            return DataRow(
                              cells: [
                                DataCell(Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textMuted,
                                  ),
                                )),
                                DataCell(
                                    Text(AppFormatters.date(item.date))),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isIncoming
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFFEF3C7),
                                      borderRadius:
                                      BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isIncoming
                                          ? 'Gelen İplik'
                                          : 'İade İplik',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isIncoming
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  item.color.isEmpty
                                      ? const Text('—',
                                      style: TextStyle(
                                          color: AppTheme.textMuted))
                                      : Container(
                                    padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4),
                                    decoration: BoxDecoration(
                                      color:
                                      const Color(0xFFF1F5F9),
                                      borderRadius:
                                      BorderRadius.circular(6),
                                      border: Border.all(
                                          color:
                                          AppTheme.borderLight),
                                    ),
                                    child: Text(
                                      item.color,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(Text(
                                  AppFormatters.kg(item.kg),
                                  style: AppTheme.tabularNumberStyle
                                      .copyWith(
                                      fontWeight: FontWeight.w700),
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
                                      onPressed: () => _openYarnDrawer(
                                        defaultType: item.type,
                                        existing: item,
                                      ),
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

class _YarnForm extends ConsumerStatefulWidget {
  final YarnTransactionType defaultType;
  final YarnTransactionModel? existing;

  const _YarnForm({required this.defaultType, this.existing});

  @override
  ConsumerState<_YarnForm> createState() => _YarnFormState();
}

class _YarnFormState extends ConsumerState<_YarnForm> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _selectedDate;
  late YarnTransactionType _type;
  late TextEditingController _colorController;
  late TextEditingController _kgController;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedDate = e?.date ?? DateTime.now();
    _type = e?.type ?? widget.defaultType;
    _colorController = TextEditingController(text: e?.color ?? '');
    _kgController =
        TextEditingController(text: e != null ? e.kg.toString() : '');
  }

  @override
  void dispose() {
    _colorController.dispose();
    _kgController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final item = YarnTransactionModel(
      id: widget.existing?.id,
      date: _selectedDate,
      type: _type,
      color: _colorController.text.trim(),
      kg: double.parse(_kgController.text.trim().replaceAll(',', '.')),
    );

    final notifier = ref.read(yarnProvider.notifier);
    if (widget.existing == null) {
      await notifier.addTransaction(item);
    } else {
      await notifier.updateTransaction(item);
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final existingColors = (ref.watch(yarnProvider).value ?? [])
        .map((e) => e.color.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList();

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
          const Text('İşlem Türü',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<YarnTransactionType>(
            value: _type,
            items: const [
              DropdownMenuItem(
                  value: YarnTransactionType.incoming,
                  child: Text('Gelen İplik')),
              DropdownMenuItem(
                  value: YarnTransactionType.returned,
                  child: Text('İade İplik')),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _type = val);
            },
          ),
          const SizedBox(height: 16),
          const Text('İplik Rengi',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _colorController.text),
            optionsBuilder: (textEditingValue) {
              if (textEditingValue.text.isEmpty) {
                return existingColors;
              }
              return existingColors.where((c) => c
                  .toLowerCase()
                  .contains(textEditingValue.text.toLowerCase()));
            },
            onSelected: (selection) => _colorController.text = selection,
            fieldViewBuilder:
                (context, textController, focusNode, onFieldSubmitted) {
              textController.addListener(() {
                _colorController.text = textController.text;
              });
              return TextFormField(
                controller: textController,
                focusNode: focusNode,
                decoration: const InputDecoration(
                    hintText: 'Örn: Siyah, Ekru, Lacivert'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'İplik rengi girin'
                    : null,
              );
            },
          ),
          const SizedBox(height: 16),
          const Text('Miktar (KG)',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _kgController,
            keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: 'Örn: 250'),
            validator: (v) => (v == null ||
                double.tryParse(v.replaceAll(',', '.')) == null)
                ? 'Geçerli bir KG girin'
                : null,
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