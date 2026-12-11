import 'dart:io';
import 'package:path/path.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../features/payments/models/payment_model.dart';
import '../../features/production/models/production_model.dart';
import '../../features/yarn/models/yarn_transaction_model.dart';
import '../database/database_helper.dart';
import 'formatters.dart';

class PdfExportService {
  static const PdfColor _headerBg = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _totalRowBg = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _highlightRowBg = PdfColor.fromInt(0xFFDCFCE7);
  static const PdfColor _highlightText = PdfColor.fromInt(0xFF14532D);
  static const PdfColor _zebraBg = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFF94A3B8);

  static String _timestamp() {
    return DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
  }

  static pw.Widget _simpleTitle(String title) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      margin: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _headerBg, width: 1.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
              color: _headerBg,
            ),
          ),
          pw.Text(
            'Tarih: ${AppFormatters.date(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  static pw.Widget _cell(
      String text, {
        pw.Alignment alignment = pw.Alignment.centerLeft,
        bool isHeader = false,
        bool isBold = false,
        double fontSize = 9,
        PdfColor? textColor,
        pw.EdgeInsets padding =
        const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      }) {
    return pw.Container(
      alignment: alignment,
      padding: padding,
      child: pw.Text(
        text,
        maxLines: 1,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight:
          (isHeader || isBold) ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: textColor ?? (isHeader ? PdfColors.white : PdfColors.black),
        ),
      ),
    );
  }

  // 1. DOSYA: ÜRETİM LİSTESİ PDF (Dengeli Sütunlar + Tek Satır TOPLAM)
  static Future<String> exportProductionPdf({
    required List<ProductionModel> productions,
  }) async {
    final pdf = pw.Document();
    final regularFont = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    int totalQty = 0;
    double totalYarnKg = 0;
    double totalMoney = 0;

    final List<pw.TableRow> tableRows = [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _headerBg),
        children: [
          _cell('No', alignment: pw.Alignment.center, isHeader: true),
          _cell('Tarih', isHeader: true),
          _cell('Model', isHeader: true),
          _cell('Adet', alignment: pw.Alignment.centerRight, isHeader: true),
          _cell('Dakika', alignment: pw.Alignment.centerRight, isHeader: true),
          _cell('Ücret/Dk',
              alignment: pw.Alignment.centerRight, isHeader: true),
          _cell('İplik Kg',
              alignment: pw.Alignment.centerRight, isHeader: true),
          _cell('Total', alignment: pw.Alignment.centerRight, isHeader: true),
        ],
      ),
    ];

    for (int i = 0; i < productions.length; i++) {
      final p = productions[i];
      totalQty += p.quantity;
      totalYarnKg += p.yarnKg;
      totalMoney += p.totalAmount;

      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: i.isOdd ? _zebraBg : PdfColors.white,
          ),
          children: [
            _cell('${i + 1}', alignment: pw.Alignment.center, isBold: true),
            _cell(AppFormatters.date(p.date)),
            _cell(p.modelCode, isBold: true),
            _cell(AppFormatters.integer(p.quantity),
                alignment: pw.Alignment.centerRight),
            _cell(AppFormatters.number(p.minutes),
                alignment: pw.Alignment.centerRight),
            _cell(AppFormatters.currency(p.minutePrice),
                alignment: pw.Alignment.centerRight),
            _cell(AppFormatters.number(p.yarnKg),
                alignment: pw.Alignment.centerRight),
            _cell(AppFormatters.currency(p.totalAmount),
                alignment: pw.Alignment.centerRight, isBold: true),
          ],
        ),
      );
    }

    // Tek Satıra Tam Oturan Belirgin Sonuç Satırı
    tableRows.add(
      pw.TableRow(
        decoration: const pw.BoxDecoration(
          color: _totalRowBg,
          border: pw.Border(
            top: pw.BorderSide(color: _headerBg, width: 1.5),
            bottom: pw.BorderSide(color: _headerBg, width: 1.5),
          ),
        ),
        children: [
          _cell('', padding: const pw.EdgeInsets.symmetric(vertical: 8)),
          _cell('TOPLAM',
              isBold: true,
              fontSize: 9.5,
              textColor: _headerBg,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          _cell('${productions.length} Kalem',
              isBold: true,
              fontSize: 8.5,
              textColor: PdfColors.grey800,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          _cell('${AppFormatters.integer(totalQty)} Adet',
              alignment: pw.Alignment.centerRight,
              isBold: true,
              fontSize: 9,
              textColor: _headerBg,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          _cell('', padding: const pw.EdgeInsets.symmetric(vertical: 8)),
          _cell('', padding: const pw.EdgeInsets.symmetric(vertical: 8)),
          _cell('${AppFormatters.number(totalYarnKg)} kg',
              alignment: pw.Alignment.centerRight,
              isBold: true,
              fontSize: 9,
              textColor: _headerBg,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          _cell(AppFormatters.currency(totalMoney),
              alignment: pw.Alignment.centerRight,
              isBold: true,
              fontSize: 9.5,
              textColor: _highlightText,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
        ],
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        header: (_) => _simpleTitle('ÜRETİM LİSTESİ'),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Sayfa ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.Table(
            border: pw.TableBorder.all(color: _borderColor, width: 0.6),
            columnWidths: const {
              0: pw.FixedColumnWidth(26), // No
              1: pw.FixedColumnWidth(62), // Tarih
              2: pw.FixedColumnWidth(58), // Model (daraltıldı)
              3: pw.FlexColumnWidth(1.1), // Adet
              4: pw.FlexColumnWidth(0.8), // Dakika
              5: pw.FlexColumnWidth(0.9), // Ücret/Dk
              6: pw.FlexColumnWidth(1.45), // İplik Kg (genişletildi)
              7: pw.FlexColumnWidth(1.45), // Total (genişletildi)
            },
            children: tableRows,
          ),
        ],
      ),
    );

    final pdfBytes = await pdf.save();
    final pdfDir = await DatabaseHelper.getTargetExportDir(subFolder: 'PDF');
    final fileName = 'Uretim_Listesi_${_timestamp()}.pdf';
    final filePath = join(pdfDir.path, fileName);
    await File(filePath).writeAsBytes(pdfBytes);

    return filePath;
  }

  // 2. DOSYA: PARA ÖZETİ PDF
  static Future<String> exportPaymentsPdf({
    required List<PaymentModel> payments,
    required double totalFee,
    required double totalCollected,
    required double remainingMoney,
  }) async {
    final pdf = pw.Document();
    final regularFont = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    final List<pw.TableRow> paymentRows = [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _headerBg),
        children: [
          _cell('No', alignment: pw.Alignment.center, isHeader: true),
          _cell('Tarih', isHeader: true),
          _cell('Ödeme Türü', isHeader: true),
          _cell('Açıklama', isHeader: true),
          _cell('Alınan Para',
              alignment: pw.Alignment.centerRight, isHeader: true),
        ],
      ),
    ];

    for (int i = 0; i < payments.length; i++) {
      final pay = payments[i];
      paymentRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: i.isOdd ? _zebraBg : PdfColors.white,
          ),
          children: [
            _cell('${i + 1}', alignment: pw.Alignment.center, isBold: true),
            _cell(AppFormatters.date(pay.date)),
            _cell(pay.paymentType, isBold: true),
            _cell(pay.description.isEmpty ? '-' : pay.description),
            _cell(AppFormatters.currency(pay.amount),
                alignment: pw.Alignment.centerRight, isBold: true),
          ],
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        header: (_) => _simpleTitle('PARA ÖZETİ'),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Sayfa ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.Table(
            border: pw.TableBorder.all(color: _borderColor, width: 0.6),
            columnWidths: const {
              0: pw.FixedColumnWidth(30),
              1: pw.FixedColumnWidth(72),
              2: pw.FixedColumnWidth(85),
              3: pw.FlexColumnWidth(2),
              4: pw.FixedColumnWidth(105),
            },
            children: paymentRows,
          ),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 270,
              child: pw.Table(
                border: pw.TableBorder.all(color: _headerBg, width: 1),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: _totalRowBg),
                    children: [
                      _cell('Toplam Para',
                          isBold: true, fontSize: 10, textColor: _headerBg),
                      _cell(AppFormatters.currency(totalFee),
                          alignment: pw.Alignment.centerRight,
                          isBold: true,
                          fontSize: 10,
                          textColor: _headerBg),
                    ],
                  ),
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.white),
                    children: [
                      _cell('Alınan Para',
                          isBold: true, fontSize: 10, textColor: _headerBg),
                      _cell(AppFormatters.currency(totalCollected),
                          alignment: pw.Alignment.centerRight,
                          isBold: true,
                          fontSize: 10,
                          textColor: _headerBg),
                    ],
                  ),
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: _highlightRowBg),
                    children: [
                      _cell('KALAN PARA',
                          isBold: true,
                          fontSize: 11,
                          textColor: _highlightText,
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8)),
                      _cell(AppFormatters.currency(remainingMoney),
                          alignment: pw.Alignment.centerRight,
                          isBold: true,
                          fontSize: 11,
                          textColor: _highlightText,
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final pdfBytes = await pdf.save();
    final pdfDir = await DatabaseHelper.getTargetExportDir(subFolder: 'PDF');
    final fileName = 'Para_Ozeti_${_timestamp()}.pdf';
    final filePath = join(pdfDir.path, fileName);
    await File(filePath).writeAsBytes(pdfBytes);

    return filePath;
  }

  // 3. DOSYA: İPLİK ÖZETİ PDF
  static Future<String> exportYarnPdf({
    required List<YarnTransactionModel> transactions,
    double usedYarnKg = 0,
    double remainingYarnStock = 0,
  }) async {
    final pdf = pw.Document();
    final regularFont = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    final incomingList = transactions
        .where((t) => t.type == YarnTransactionType.incoming)
        .toList();
    final returnedList = transactions
        .where((t) => t.type == YarnTransactionType.returned)
        .toList();

    final totalIncoming = incomingList.fold<double>(0, (s, e) => s + e.kg);
    final totalReturned = returnedList.fold<double>(0, (s, e) => s + e.kg);

    pw.Table buildYarnTable({
      required List<YarnTransactionModel> items,
      required String totalLabel,
      required double totalKg,
    }) {
      final List<pw.TableRow> rows = [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _headerBg),
          children: [
            _cell('No', alignment: pw.Alignment.center, isHeader: true),
            _cell('Tarih', isHeader: true),
            _cell('İplik Adı', isHeader: true),
            _cell('Kilo', alignment: pw.Alignment.centerRight, isHeader: true),
          ],
        ),
      ];

      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        rows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: i.isOdd ? _zebraBg : PdfColors.white,
            ),
            children: [
              _cell('${i + 1}', alignment: pw.Alignment.center, isBold: true),
              _cell(AppFormatters.date(item.date)),
              _cell(item.color.isEmpty ? '-' : item.color, isBold: true),
              _cell(AppFormatters.kg(item.kg),
                  alignment: pw.Alignment.centerRight, isBold: true),
            ],
          ),
        );
      }

      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: _totalRowBg,
            border: pw.Border(
              top: pw.BorderSide(color: _headerBg, width: 1.5),
              bottom: pw.BorderSide(color: _headerBg, width: 1.5),
            ),
          ),
          children: [
            _cell('', padding: const pw.EdgeInsets.symmetric(vertical: 8)),
            _cell(totalLabel,
                isBold: true,
                fontSize: 10,
                textColor: _headerBg,
                padding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
            _cell('${items.length} Kalem',
                isBold: true,
                fontSize: 9,
                textColor: PdfColors.grey800,
                padding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
            _cell(AppFormatters.kg(totalKg),
                alignment: pw.Alignment.centerRight,
                isBold: true,
                fontSize: 10.5,
                textColor: _highlightText,
                padding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          ],
        ),
      );

      return pw.Table(
        border: pw.TableBorder.all(color: _borderColor, width: 0.6),
        columnWidths: const {
          0: pw.FixedColumnWidth(32),
          1: pw.FixedColumnWidth(80),
          2: pw.FlexColumnWidth(2),
          3: pw.FixedColumnWidth(110),
        },
        children: rows,
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        header: (_) => _simpleTitle('İPLİK ÖZETİ'),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Sayfa ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.Text(
            'GELEN İPLİK',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: _headerBg,
            ),
          ),
          pw.SizedBox(height: 6),
          buildYarnTable(
            items: incomingList,
            totalLabel: 'Toplam Gelen İplik',
            totalKg: totalIncoming,
          ),
          pw.SizedBox(height: 22),
          pw.Text(
            'İADE İPLİK',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: _headerBg,
            ),
          ),
          pw.SizedBox(height: 6),
          buildYarnTable(
            items: returnedList,
            totalLabel: 'Toplam İade İplik',
            totalKg: totalReturned,
          ),
        ],
      ),
    );

    final pdfBytes = await pdf.save();
    final pdfDir = await DatabaseHelper.getTargetExportDir(subFolder: 'PDF');
    final fileName = 'Iplik_Ozeti_${_timestamp()}.pdf';
    final filePath = join(pdfDir.path, fileName);
    await File(filePath).writeAsBytes(pdfBytes);

    return filePath;
  }
}