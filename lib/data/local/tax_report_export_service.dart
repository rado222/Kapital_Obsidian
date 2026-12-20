import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Generates offline Cyrillic-safe Tax & Business PDF reports (for NPD / self-employed
/// reporting) and UTF-8 BOM CSV spreadsheets for Excel/Numbers.
class TaxReportExportService {
  TaxReportExportService({
    Future<Directory> Function()? tempDirProvider,
    Future<(pw.Font, pw.Font)> Function()? fontLoader,
  })  : _tempDirProvider = tempDirProvider ?? getTemporaryDirectory,
        _fontLoader = fontLoader ?? _loadBundledRobotoFonts;

  final Future<Directory> Function() _tempDirProvider;
  final Future<(pw.Font, pw.Font)> Function() _fontLoader;

  static Future<(pw.Font, pw.Font)> _loadBundledRobotoFonts() async {
    final regularData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
    return (pw.Font.ttf(regularData), pw.Font.ttf(boldData));
  }

  /// Builds an A4 PDF document with full Cyrillic + ruble sign support.
  Future<Uint8List> buildTaxReportPdfBytes({
    required DateTime periodMonth,
    required Currency baseCurrency,
    required BusinessTaxSummary taxSummary,
    required AnalyticsSummary businessSummary,
    required List<FinancialTransaction> businessTransactions,
    required Map<String, Account> accountsMap,
    required Map<String, Client> clientsMap,
    required Map<String, Category> categoriesMap,
    required bool isEn,
    DateTime? generatedAt,
  }) async {
    final (regularFont, boldFont) = await _fontLoader();
    final locale = isEn ? 'en_US' : 'ru_RU';
    final monthLabel = DateFormat.yMMMM(locale).format(periodMonth);
    final created = (generatedAt ?? DateTime.now()).toLocal();
    final createdLabel = DateFormat('dd.MM.yyyy HH:mm').format(created);
    final dateFmt = DateFormat('dd.MM.yyyy');

    final incomeTxs = businessTransactions
        .where((tx) => tx.kind == TransactionKind.income)
        .toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final expenseTxs = businessTransactions
        .where((tx) => tx.kind == TransactionKind.expense)
        .toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    final doc = pw.Document(
      title: isEn
          ? 'Kapital Pro — Business & Tax Report ($monthLabel)'
          : 'Капитал Pro — Налоговый и бизнес-отчёт ($monthLabel)',
      author: 'Kapital Pro',
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    const accent = PdfColor.fromInt(0xFF0A7E75);
    const darkBg = PdfColor.fromInt(0xFF121419);
    const softGray = PdfColor.fromInt(0xFFF3F4F6);
    const borderGray = PdfColor.fromInt(0xFFD1D5DB);
    const mutedText = PdfColor.fromInt(0xFF4B5563);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 30),
        footer: (ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: borderGray, width: 0.6),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                isEn
                    ? 'Generated locally in Kapital Pro • $createdLabel'
                    : 'Сформировано локально в Капитал Pro • $createdLabel',
                style: const pw.TextStyle(fontSize: 8.5, color: mutedText),
              ),
              pw.Text(
                isEn
                    ? 'Page ${ctx.pageNumber} / ${ctx.pagesCount}'
                    : 'Стр. ${ctx.pageNumber} / ${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 8.5, color: mutedText),
              ),
            ],
          ),
        ),
        build: (ctx) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: const pw.BoxDecoration(
              color: darkBg,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      isEn
                          ? 'KAPITAL PRO — BUSINESS & TAX REPORT'
                          : 'КАПИТАЛ PRO — НАЛОГОВЫЙ ОТЧЁТ (НПД)',
                      style: const pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      isEn
                          ? 'Period: $monthLabel • Currency: ${baseCurrency.code}'
                          : 'Период: $monthLabel • Базовая валюта: ${baseCurrency.code}',
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColor.fromInt(0xFFD1D5DB),
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: const pw.BoxDecoration(
                    color: accent,
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Text(
                    isEn
                        ? 'Tax ${taxSummary.formattedRatePercent}'
                        : 'Ставка НПД ${taxSummary.formattedRatePercent}',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              _kpiBox(
                label: isEn ? 'Business Revenue' : 'Выручка бизнеса',
                value: taxSummary.grossRevenue.format(locale: locale),
                bg: softGray,
                border: borderGray,
                valueColor: const PdfColor.fromInt(0xFF15803D),
              ),
              pw.SizedBox(width: 8),
              _kpiBox(
                label: isEn ? 'Business Expenses' : 'Рабочие расходы',
                value: taxSummary.businessExpenses.format(locale: locale),
                bg: softGray,
                border: borderGray,
                valueColor: const PdfColor.fromInt(0xFFBE123C),
              ),
              pw.SizedBox(width: 8),
              _kpiBox(
                label: isEn
                    ? 'Estimated Tax (${taxSummary.formattedRatePercent})'
                    : 'Налог (${taxSummary.formattedRatePercent})',
                value: taxSummary.estimatedTax.format(locale: locale),
                bg: softGray,
                border: borderGray,
                valueColor: const PdfColor.fromInt(0xFFB45309),
              ),
              pw.SizedBox(width: 8),
              _kpiBox(
                label: isEn ? 'Net After Tax' : 'Чистая прибыль',
                value: taxSummary.netProfitAfterTax.format(locale: locale),
                bg: softGray,
                border: borderGray,
                valueColor: darkBg,
              ),
            ],
          ),
          if (businessSummary.flowByAccount.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              isEn ? 'Business Accounts Summary' : 'Сводка по бизнес-счетам',
              style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderGray, width: 0.5),
              headerDecoration: const pw.BoxDecoration(color: softGray),
              headerStyle: const pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.8),
              cellAlignment: pw.Alignment.centerLeft,
              headers: [
                isEn ? 'Account' : 'Счёт',
                isEn ? 'Income' : 'Поступления',
                isEn ? 'Expenses' : 'Расходы',
                isEn ? 'Net' : 'Итог',
              ],
              data: [
                for (final flow in businessSummary.flowByAccount)
                  [
                    flow.account.name,
                    flow.incomeInBase.format(locale: locale),
                    flow.expenseInBase.format(locale: locale),
                    flow.netInBase.format(locale: locale),
                  ],
              ],
            ),
          ],
          pw.SizedBox(height: 16),
          pw.Text(
            isEn
                ? 'Income Ledger (${incomeTxs.length})'
                : 'Реестр доходов для налоговой (${incomeTxs.length})',
            style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (incomeTxs.isEmpty)
            pw.Text(
              isEn
                  ? 'No business income transactions recorded for this month.'
                  : 'За выбранный месяц поступлений по бизнес-счетам нет.',
              style: const pw.TextStyle(fontSize: 9, color: mutedText),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderGray, width: 0.5),
              headerDecoration: const pw.BoxDecoration(color: softGray),
              headerStyle: const pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.6),
              headers: [
                isEn ? 'Date' : 'Дата',
                isEn ? 'Client / Note' : 'Клиент / Описание',
                isEn ? 'Account' : 'Счёт',
                isEn ? 'Amount' : 'Сумма',
              ],
              data: [
                for (final tx in incomeTxs)
                  [
                    dateFmt.format(tx.occurredAt.toLocal()),
                    _describeTransaction(tx, clientsMap, categoriesMap),
                    accountsMap[tx.accountId]?.name ?? '—',
                    tx.amount.format(locale: locale),
                  ],
              ],
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            isEn
                ? 'Business Expenses (${expenseTxs.length})'
                : 'Реестр рабочих расходов (${expenseTxs.length})',
            style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (expenseTxs.isEmpty)
            pw.Text(
              isEn
                  ? 'No business expenses recorded for this month.'
                  : 'За выбранный месяц расходов по бизнес-счетам нет.',
              style: const pw.TextStyle(fontSize: 9, color: mutedText),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderGray, width: 0.5),
              headerDecoration: const pw.BoxDecoration(color: softGray),
              headerStyle: const pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.6),
              headers: [
                isEn ? 'Date' : 'Дата',
                isEn ? 'Category / Note' : 'Категория / Описание',
                isEn ? 'Account' : 'Счёт',
                isEn ? 'Amount' : 'Сумма',
              ],
              data: [
                for (final tx in expenseTxs)
                  [
                    dateFmt.format(tx.occurredAt.toLocal()),
                    _describeTransaction(tx, clientsMap, categoriesMap),
                    accountsMap[tx.accountId]?.name ?? '—',
                    tx.amount.format(locale: locale),
                  ],
              ],
            ),
        ],
      ),
    );

    return doc.save();
  }

  /// Builds a UTF-8 with BOM semicolon-separated CSV readable directly in Excel.
  String buildTaxReportCsv({
    required DateTime periodMonth,
    required BusinessTaxSummary taxSummary,
    required List<FinancialTransaction> businessTransactions,
    required Map<String, Account> accountsMap,
    required Map<String, Client> clientsMap,
    required Map<String, Category> categoriesMap,
    required bool isEn,
  }) {
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final sorted = [...businessTransactions]
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      isEn
          ? 'Date;Type;Account;Client;Category;Note;Amount;Currency'
          : 'Дата;Тип;Счёт;Клиент;Категория;Описание;Сумма;Валюта',
    );
    for (final tx in sorted) {
      if (tx.kind == TransactionKind.transfer) continue;
      final kindLabel = tx.kind == TransactionKind.income
          ? (isEn ? 'Income' : 'Доход')
          : (isEn ? 'Expense' : 'Расход');
      final accName = accountsMap[tx.accountId]?.name ?? '';
      final clientName =
          tx.clientId != null ? (clientsMap[tx.clientId]?.name ?? '') : '';
      final catName =
          tx.categoryId != null ? (categoriesMap[tx.categoryId]?.name ?? '') : '';
      final note = tx.note ?? '';
      final amount = tx.amount.toPlainInputString();
      buffer.writeln(
        [
          dateFmt.format(tx.occurredAt.toLocal()),
          kindLabel,
          accName,
          clientName,
          catName,
          note,
          amount,
          tx.currency.code,
        ].map(_csvCell).join(';'),
      );
    }

    buffer.writeln('');
    buffer.writeln(
      '${isEn ? 'Business Revenue' : 'Выручка бизнеса'};${taxSummary.grossRevenue.toPlainInputString()};${taxSummary.grossRevenue.currency.code}',
    );
    buffer.writeln(
      '${isEn ? 'Business Expenses' : 'Рабочие расходы'};${taxSummary.businessExpenses.toPlainInputString()};${taxSummary.businessExpenses.currency.code}',
    );
    buffer.writeln(
      '${isEn ? 'Estimated Tax' : 'Расчётный налог'} (${taxSummary.formattedRatePercent});${taxSummary.estimatedTax.toPlainInputString()};${taxSummary.estimatedTax.currency.code}',
    );
    buffer.writeln(
      '${isEn ? 'Net Profit After Tax' : 'Чистая прибыль после налога'};${taxSummary.netProfitAfterTax.toPlainInputString()};${taxSummary.netProfitAfterTax.currency.code}',
    );
    return buffer.toString();
  }

  Future<File> writeTempReportFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final tempDir = await _tempDirProvider();
    if (!tempDir.existsSync()) {
      await tempDir.create(recursive: true);
    }
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<File> writeTempCsvFile({
    required String fileName,
    required String csvContent,
  }) {
    return writeTempReportFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(csvContent)),
    );
  }

  pw.Widget _kpiBox({
    required String label,
    required String value,
    required PdfColor bg,
    required PdfColor border,
    required PdfColor valueColor,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(9),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
          border: pw.Border.all(color: border, width: 0.5),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColor.fromInt(0xFF4B5563),
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _describeTransaction(
    FinancialTransaction tx,
    Map<String, Client> clientsMap,
    Map<String, Category> categoriesMap,
  ) {
    final parts = <String>[];
    if (tx.clientId != null && clientsMap[tx.clientId] != null) {
      parts.add(clientsMap[tx.clientId]!.name);
    }
    if (tx.categoryId != null && categoriesMap[tx.categoryId] != null) {
      parts.add(categoriesMap[tx.categoryId]!.name);
    }
    final note = tx.note?.trim();
    if (note != null && note.isNotEmpty) {
      parts.add(note);
    }
    return parts.isEmpty ? '—' : parts.join(' • ');
  }

  String _csvCell(String raw) {
    final escaped = raw.replaceAll('"', '""').replaceAll('\n', ' ');
    if (escaped.contains(';') || escaped.contains('"')) {
      return '"$escaped"';
    }
    return escaped;
  }
}
