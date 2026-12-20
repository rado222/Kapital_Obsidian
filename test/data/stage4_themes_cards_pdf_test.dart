import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/data/local/tax_report_export_service.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/use_cases/compute_analytics_use_case.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
  });

  group('AppThemePreset & 6 interface palettes', () {
    test('builds light and dark themes cleanly and AMOLED uses pure black', () {
      expect(AppThemePreset.values.length, 6);
      expect(AppThemePreset.fromKey('amoled'), AppThemePreset.amoled);
      expect(AppThemePreset.fromKey('unknown'), AppThemePreset.obsidian);

      final amoledDark = AppTheme.dark(AppThemePreset.amoled);
      expect(amoledDark.scaffoldBackgroundColor.toARGB32(), 0xFF000000);

      for (final preset in AppThemePreset.values) {
        expect(AppTheme.dark(preset).colorScheme.primary, isNotNull);
        expect(AppTheme.light(preset).colorScheme.primary, isNotNull);
      }
    });
  });

  group('CardSkinCatalog 18 basic styles + 15 art skins', () {
    test('has 33 unique styles with valid gradient or asset configuration', () {
      expect(CardSkinCatalog.basicStyles.length, 18);
      expect(CardSkinCatalog.artSkins.length, 15);
      expect(CardSkinCatalog.all.length, 33);

      final ids = <String>{};
      for (final skin in CardSkinCatalog.all) {
        expect(ids.add(skin.id), isTrue, reason: 'Duplicate skin id: ${skin.id}');
        expect(CardSkinCatalog.byId(skin.id), same(skin));
        if (skin.isBasicStyle) {
          expect(skin.assetPath, isNull);
          expect(skin.gradientColorsArgb, isNotNull);
          expect(skin.gradientColorsArgb!.length, greaterThanOrEqualTo(2));
        } else {
          expect(skin.assetPath, isNotNull);
        }
      }
    });
  });

  group('Money inline integer expression calculator', () {
    test('evaluates arithmetic expressions accurately without double', () {
      expect(
        Money.tryParse('2500 + 800', CurrencyCatalog.rub)?.minorUnits,
        330000,
      );
      expect(
        Money.tryParse('1500 * 2 + 350,50', CurrencyCatalog.rub)?.minorUnits,
        335050,
      );
      expect(
        Money.tryParse('5000 - 1250', CurrencyCatalog.rub)?.minorUnits,
        375000,
      );
      expect(
        Money.tryParse('4000 / 2', CurrencyCatalog.rub)?.minorUnits,
        200000,
      );
      expect(
        Money.tryParse('1500 × 3 − 500', CurrencyCatalog.rub)?.minorUnits,
        400000,
      );
      expect(
        Money.tryParse('100 / 3', CurrencyCatalog.rub)?.minorUnits,
        3333, // 33.33 ₽
      );
      expect(Money.tryParse('100 / 0', CurrencyCatalog.rub), isNull);
      expect(Money.tryParse('2500 +', CurrencyCatalog.rub), isNull);
    });
  });

  group('TaxReportExportService Cyrillic PDF & CSV', () {
    test('generates valid Cyrillic PDF bytes with bundled Roboto TTF and UTF-8 BOM CSV',
        () async {
      final regularBytes =
          await File('assets/fonts/Roboto-Regular.ttf').readAsBytes();
      final boldBytes =
          await File('assets/fonts/Roboto-Bold.ttf').readAsBytes();

      final service = TaxReportExportService(
        fontLoader: () async => (
          pw.Font.ttf(ByteData.sublistView(regularBytes)),
          pw.Font.ttf(ByteData.sublistView(boldBytes)),
        ),
      );

      final now = DateTime.utc(2026, 12, 20, 12);
      final account = Account(
        id: 'acc_biz',
        name: 'Сбер Бизнес',
        type: AccountType.card,
        currency: CurrencyCatalog.rub,
        initialBalanceMinor: 0,
        cachedBalanceMinor: 500000,
        iconKey: 'card',
        colorArgb: 0xFF15803D,
        includeInTotal: true,
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );
      final client = Client(
        id: 'cl_1',
        name: 'Мария Иванова',
        phone: '+79991234567',
        colorArgb: 0xFF0F766E,
        createdAt: now,
        updatedAt: now,
      );
      const expenseCat = Category(
        id: 'cat_mat',
        name: 'Материалы',
        kind: CategoryKind.expense,
        iconKey: 'shopping',
        colorArgb: 0xFFD97706,
        isSystem: false,
        isArchived: false,
        sortOrder: 1,
      );
      final txs = [
        FinancialTransaction(
          id: 'tx_inc',
          kind: TransactionKind.income,
          accountId: account.id,
          currency: CurrencyCatalog.rub,
          amountMinor: 450000,
          clientId: client.id,
          note: 'Маникюр + покрытие',
          occurredAt: DateTime.utc(2026, 12, 15, 14),
          createdAt: now,
          updatedAt: now,
        ),
        FinancialTransaction(
          id: 'tx_exp',
          kind: TransactionKind.expense,
          accountId: account.id,
          currency: CurrencyCatalog.rub,
          amountMinor: 120000,
          categoryId: expenseCat.id,
          note: 'Закупка расходников',
          occurredAt: DateTime.utc(2026, 12, 16, 10),
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final businessSummary = const ComputeAnalyticsUseCase().execute(
        baseCurrency: CurrencyCatalog.rub,
        rateTable: ExchangeRateTable(const []),
        accounts: [account],
        categories: const [expenseCat],
        periodTransactions: txs,
        budgets: const [],
        periodStart: DateTime(2026, 12, 1),
        periodEnd: DateTime(2026, 12, 31),
        pendingSyncCount: 0,
        clients: [client],
      );
      final taxSummary = const ComputeBusinessTaxUseCase().execute(
        grossRevenue: businessSummary.periodIncome,
        businessExpenses: businessSummary.periodExpense,
        taxRateBps: 400,
      );

      final pdfBytes = await service.buildTaxReportPdfBytes(
        periodMonth: DateTime(2026, 12, 1),
        baseCurrency: CurrencyCatalog.rub,
        taxSummary: taxSummary,
        businessSummary: businessSummary,
        businessTransactions: txs,
        accountsMap: {account.id: account},
        clientsMap: {client.id: client},
        categoriesMap: {expenseCat.id: expenseCat},
        isEn: false,
        generatedAt: now,
      );

      expect(pdfBytes.length, greaterThan(5000));
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      final csv = service.buildTaxReportCsv(
        periodMonth: DateTime(2026, 12, 1),
        taxSummary: taxSummary,
        businessTransactions: txs,
        accountsMap: {account.id: account},
        clientsMap: {client.id: client},
        categoriesMap: {expenseCat.id: expenseCat},
        isEn: false,
      );
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('Мария Иванова'));
      expect(csv, contains('Сбер Бизнес'));
      expect(csv, contains('4500'));
      expect(csv, contains('180')); // 4% of 4500 ₽ = 180 ₽
    });
  });
}
