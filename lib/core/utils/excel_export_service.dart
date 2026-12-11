import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import '../../features/payments/models/payment_model.dart';
import '../../features/production/models/production_model.dart';
import '../../features/yarn/models/yarn_transaction_model.dart';
import '../database/database_helper.dart';
import 'formatters.dart';

class ExcelExportService {
  static Future<Directory> _getExportDir() async {
    return await DatabaseHelper.getTargetExportDir(subFolder: 'Excel');
  }

  static String _timestamp() {
    return DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
  }

  static String _formatExcelDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  static CellStyle _headerStyle() {
    return CellStyle(
      fontFamily: getFontFamily(FontFamily.Arial),
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#D9D9D9'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle _summaryStyle() {
    return CellStyle(
      fontFamily: getFontFamily(FontFamily.Arial),
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#C0C0C0'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle _summaryRightStyle() {
    return CellStyle(
      fontFamily: getFontFamily(FontFamily.Arial),
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#C0C0C0'),
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle _rightAlignStyle() {
    return CellStyle(
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle _sectionTitleStyle() {
    return CellStyle(
      fontFamily: getFontFamily(FontFamily.Arial),
      bold: true,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static void _styleRow(Sheet sheet, int rowIndex, int colCount, CellStyle style) {
    for (int c = 0; c < colCount; c++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: rowIndex))
          .cellStyle = style;
    }
  }

  // 1. DOSYA: ÜRETİM LİSTESİ
  static Future<String> exportProductionExcel({
    required List<ProductionModel> productions,
  }) async {
    final excel = Excel.createExcel();
    const sheetName = 'Sheet1';
    final sheet = excel[sheetName];

    sheet.appendRow([
      TextCellValue('No'),
      TextCellValue('Tarih'),
      TextCellValue('Model'),
      TextCellValue('Adet'),
      TextCellValue('Dakika'),
      TextCellValue('Ücret/Dk'),
      TextCellValue('İplik Kg'),
      TextCellValue('Total'),
    ]);
    _styleRow(sheet, 0, 8, _headerStyle());

    int totalQty = 0;
    double totalYarnKg = 0;
    double totalMoney = 0;

    for (int i = 0; i < productions.length; i++) {
      final p = productions[i];
      totalQty += p.quantity;
      totalYarnKg += p.yarnKg;
      totalMoney += p.totalAmount;

      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(_formatExcelDate(p.date)),
        TextCellValue(p.modelCode),
        IntCellValue(p.quantity),
        DoubleCellValue(p.minutes),
        DoubleCellValue(p.minutePrice),
        DoubleCellValue(p.yarnKg),
        TextCellValue(AppFormatters.currency(p.totalAmount)),
      ]);

      // Total para sütununu sağa yasla
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: i + 1))
          .cellStyle = _rightAlignStyle();
    }

    sheet.appendRow([TextCellValue('')]);

    final summaryRowIndex = productions.length + 2;
    sheet.appendRow([
      TextCellValue(''),
      TextCellValue('TOPLAM'),
      TextCellValue(''),
      IntCellValue(totalQty),
      TextCellValue(''),
      TextCellValue(''),
      DoubleCellValue(double.parse(totalYarnKg.toStringAsFixed(2))),
      TextCellValue(AppFormatters.currency(totalMoney)),
    ]);
    _styleRow(sheet, summaryRowIndex, 8, _summaryStyle());
    sheet
        .cell(CellIndex.indexByColumnRow(
        columnIndex: 7, rowIndex: summaryRowIndex))
        .cellStyle = _summaryRightStyle();

    sheet.setColumnWidth(0, 6);
    sheet.setColumnWidth(1, 14);
    sheet.setColumnWidth(2, 12);
    sheet.setColumnWidth(3, 12);
    sheet.setColumnWidth(4, 11);
    sheet.setColumnWidth(5, 12);
    sheet.setColumnWidth(6, 14);
    sheet.setColumnWidth(7, 18);

    final dir = await _getExportDir();
    final filePath = join(dir.path, 'Uretim_Listesi_${_timestamp()}.xlsx');

    final fileBytes = excel.save();
    if (fileBytes != null) {
      await File(filePath).writeAsBytes(fileBytes);
    }
    return filePath;
  }

  // 2. DOSYA: PARA ÖZETİ
  static Future<String> exportPaymentsExcel({
    required List<PaymentModel> payments,
    required double totalFee,
    required double totalCollected,
    required double remainingMoney,
  }) async {
    final excel = Excel.createExcel();
    const sheetName = 'Sheet1';
    final sheet = excel[sheetName];

    sheet.appendRow([
      TextCellValue('No'),
      TextCellValue('Tarih'),
      TextCellValue('Alınan Para'),
    ]);
    _styleRow(sheet, 0, 3, _headerStyle());

    for (int i = 0; i < payments.length; i++) {
      final pay = payments[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(_formatExcelDate(pay.date)),
        TextCellValue(AppFormatters.currency(pay.amount)),
      ]);
    }

    sheet.appendRow([TextCellValue('')]);

    final baseSummaryRow = payments.length + 2;

    sheet.appendRow([
      TextCellValue(''),
      TextCellValue('Toplam Para'),
      TextCellValue(AppFormatters.currency(totalFee)),
    ]);
    _styleRow(sheet, baseSummaryRow, 3, _summaryStyle());

    sheet.appendRow([
      TextCellValue(''),
      TextCellValue('Alınan Para'),
      TextCellValue(AppFormatters.currency(totalCollected)),
    ]);
    _styleRow(sheet, baseSummaryRow + 1, 3, _summaryStyle());

    sheet.appendRow([
      TextCellValue(''),
      TextCellValue('Kalan Para'),
      TextCellValue(AppFormatters.currency(remainingMoney)),
    ]);
    _styleRow(sheet, baseSummaryRow + 2, 3, _summaryStyle());

    sheet.setColumnWidth(0, 6);
    sheet.setColumnWidth(1, 18);
    sheet.setColumnWidth(2, 20);

    final dir = await _getExportDir();
    final filePath = join(dir.path, 'Para_Ozeti_${_timestamp()}.xlsx');

    final fileBytes = excel.save();
    if (fileBytes != null) {
      await File(filePath).writeAsBytes(fileBytes);
    }
    return filePath;
  }

  // 3. DOSYA: İPLİK ÖZETİ
  static Future<String> exportYarnExcel({
    required List<YarnTransactionModel> transactions,
    double usedYarnKg = 0,
    double remainingYarnStock = 0,
  }) async {
    final excel = Excel.createExcel();
    const sheetName = 'Sheet1';
    final sheet = excel[sheetName];

    final incomingList = transactions
        .where((t) => t.type == YarnTransactionType.incoming)
        .toList();
    final returnedList = transactions
        .where((t) => t.type == YarnTransactionType.returned)
        .toList();

    final totalIncoming = incomingList.fold<double>(0, (s, e) => s + e.kg);
    final totalReturned = returnedList.fold<double>(0, (s, e) => s + e.kg);

    int currentRow = 0;

    // GELEN İPLİK BÖLÜMÜ
    sheet.appendRow([TextCellValue('GELEN İPLİK')]);
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow),
      CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: currentRow),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow))
        .cellStyle = _sectionTitleStyle();
    currentRow++;

    sheet.appendRow([
      TextCellValue('No'),
      TextCellValue('Tarih'),
      TextCellValue('İplik Adı'),
      TextCellValue('Kilo'),
    ]);
    _styleRow(sheet, currentRow, 4, _headerStyle());
    currentRow++;

    for (int i = 0; i < incomingList.length; i++) {
      final item = incomingList[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(_formatExcelDate(item.date)),
        TextCellValue(item.color.isEmpty ? '-' : item.color),
        DoubleCellValue(item.kg),
      ]);
      currentRow++;
    }

    sheet.appendRow([
      TextCellValue(''),
      TextCellValue('Toplam Gelen İplik'),
      TextCellValue(''),
      TextCellValue('${totalIncoming.toStringAsFixed(2)} kg'),
    ]);
    _styleRow(sheet, currentRow, 4, _summaryStyle());
    currentRow++;

    sheet.appendRow([TextCellValue('')]);
    currentRow++;
    sheet.appendRow([TextCellValue('')]);
    currentRow++;

    // İADE İPLİK BÖLÜMÜ
    sheet.appendRow([TextCellValue('İADE İPLİK')]);
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow),
      CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: currentRow),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow))
        .cellStyle = _sectionTitleStyle();
    currentRow++;

    sheet.appendRow([
      TextCellValue('No'),
      TextCellValue('Tarih'),
      TextCellValue('İplik Adı'),
      TextCellValue('Kilo'),
    ]);
    _styleRow(sheet, currentRow, 4, _headerStyle());
    currentRow++;

    for (int i = 0; i < returnedList.length; i++) {
      final item = returnedList[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(_formatExcelDate(item.date)),
        TextCellValue(item.color.isEmpty ? '-' : item.color),
        DoubleCellValue(item.kg),
      ]);
      currentRow++;
    }

    sheet.appendRow([
      TextCellValue(''),
      TextCellValue('Toplam İade İplik'),
      TextCellValue(''),
      TextCellValue('${totalReturned.toStringAsFixed(2)} kg'),
    ]);
    _styleRow(sheet, currentRow, 4, _summaryStyle());

    sheet.setColumnWidth(0, 6);
    sheet.setColumnWidth(1, 22);
    sheet.setColumnWidth(2, 20);
    sheet.setColumnWidth(3, 18);

    final dir = await _getExportDir();
    final filePath = join(dir.path, 'Iplik_Ozeti_${_timestamp()}.xlsx');

    final fileBytes = excel.save();
    if (fileBytes != null) {
      await File(filePath).writeAsBytes(fileBytes);
    }
    return filePath;
  }
}