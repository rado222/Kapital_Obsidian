import 'package:flutter_test/flutter_test.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/domain/use_cases/compute_analytics_use_case.dart';
import 'package:kapital/domain/use_cases/parse_schedule_notes_use_case.dart';

void main() {
  group('Money exact integer arithmetic & parsing', () {
    test('parses human input with spaces, commas, and dots without float drift', () {
      const rub = CurrencyCatalog.rub;
      expect(Money.tryParse('12 500,50', rub)?.minorUnits, 1250050);
      expect(
        Money.tryParse('0.1', rub)! + Money.tryParse('0.2', rub)!,
        const Money(minorUnits: 30, currency: CurrencyCatalog.rub),
      );
      expect(Money.tryParse('-99,99', rub)?.minorUnits, -9999);
    });

    test('converts across currencies and prefers newer inverse rate override', () {
      final seedTime = DateTime.utc(2026, 11, 1);
      final manualTime = DateTime.utc(2026, 11, 30);
      final table = ExchangeRateTable([
        ExchangeRate.tryParse(
          baseCode: 'USD',
          quoteCode: 'RUB',
          decimalRate: '92.50',
          updatedAt: seedTime,
          source: 'seed',
        )!,
        ExchangeRate.tryParse(
          baseCode: 'USD',
          quoteCode: 'CNY',
          decimalRate: '7.25',
          updatedAt: seedTime,
          source: 'seed',
        )!,
        // Newer manual override in reverse direction: 1 RUB = 0.01 USD (100 RUB/USD)
        ExchangeRate.tryParse(
          baseCode: 'RUB',
          quoteCode: 'USD',
          decimalRate: '0.01',
          updatedAt: manualTime,
          source: 'manual',
        )!,
      ]);

      const usd100 = Money(minorUnits: 10000, currency: CurrencyCatalog.usd);
      final inRub = table.convert(usd100, CurrencyCatalog.rub);
      expect(inRub.minorUnits, 1000000); // 10 000.00 ₽ using newer manual rate

      const cny725 = Money(minorUnits: 72500, currency: CurrencyCatalog.cny);
      final cnyInRub = table.convert(cny725, CurrencyCatalog.rub);
      expect(cnyInRub.minorUnits, 1000000);
    });
  });

  group('WorkScheduleConfig rotation math', () {
    test('classifies 2/2 and 3/1 and 5/2 schedules accurately across month boundaries', () {
      final anchor = DateTime(2026, 11, 2); // Monday
      final twoByTwo = WorkScheduleConfig(
        enabled: true,
        workDays: 2,
        offDays: 2,
        anchorDate: anchor,
        presetName: '2/2',
      );
      expect(twoByTwo.classify(DateTime(2026, 11, 2)), WorkDayKind.work);
      expect(twoByTwo.classify(DateTime(2026, 11, 3)), WorkDayKind.work);
      expect(twoByTwo.classify(DateTime(2026, 11, 4)), WorkDayKind.off);
      expect(twoByTwo.classify(DateTime(2026, 11, 5)), WorkDayKind.off);
      expect(twoByTwo.classify(DateTime(2026, 11, 6)), WorkDayKind.work);
      // Day before anchor also wraps cleanly backwards
      expect(twoByTwo.classify(DateTime(2026, 11, 1)), WorkDayKind.off);

      final threeByOne = WorkScheduleConfig(
        enabled: true,
        workDays: 3,
        offDays: 1,
        anchorDate: anchor,
        presetName: '3/1',
      );
      expect(threeByOne.classify(DateTime(2026, 11, 2)), WorkDayKind.work);
      expect(threeByOne.classify(DateTime(2026, 11, 4)), WorkDayKind.work);
      expect(threeByOne.classify(DateTime(2026, 11, 5)), WorkDayKind.off);

      final decoded = WorkScheduleConfig.fromJsonString(threeByOne.toJsonString());
      expect(decoded, threeByOne);
    });
  });

  group('ComputeAnalyticsUseCase', () {
    test('computes income & expense category breakdown and ignores transfers', () {
      const useCase = ComputeAnalyticsUseCase();
      final now = DateTime(2026, 11, 15, 12, 0);
      final summary = useCase.execute(
        baseCurrency: CurrencyCatalog.rub,
        rateTable: ExchangeRateTable(const []),
        accounts: [
          Account(
            id: 'a1',
            name: 'Карта',
            type: AccountType.card,
            currency: CurrencyCatalog.rub,
            initialBalanceMinor: 500000,
            cachedBalanceMinor: 500000,
            iconKey: 'card',
            colorArgb: 0xFF1E3A8A,
            includeInTotal: true,
            isArchived: false,
            sortOrder: 0,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        categories: const [
          Category(
            id: 'c_exp',
            name: 'Продукты',
            kind: CategoryKind.expense,
            iconKey: 'groceries',
            colorArgb: 0xFF2E7D32,
            isSystem: true,
            isArchived: false,
            sortOrder: 0,
          ),
          Category(
            id: 'c_inc',
            name: 'Клиенты',
            kind: CategoryKind.income,
            iconKey: 'business',
            colorArgb: 0xFF0D9488,
            isSystem: true,
            isArchived: false,
            sortOrder: 0,
          ),
        ],
        periodTransactions: [
          FinancialTransaction(
            id: 't1',
            kind: TransactionKind.income,
            accountId: 'a1',
            currency: CurrencyCatalog.rub,
            amountMinor: 1000000,
            categoryId: 'c_inc',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
          FinancialTransaction(
            id: 't2',
            kind: TransactionKind.expense,
            accountId: 'a1',
            currency: CurrencyCatalog.rub,
            amountMinor: 300000,
            categoryId: 'c_exp',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
          FinancialTransaction(
            id: 't3',
            kind: TransactionKind.transfer,
            accountId: 'a1',
            destinationAccountId: 'a2',
            currency: CurrencyCatalog.rub,
            amountMinor: 200000,
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        budgets: const [],
        periodStart: DateTime(2026, 11, 1),
        periodEnd: DateTime(2026, 11, 30),
        pendingSyncCount: 1,
      );

      expect(summary.periodIncome.minorUnits, 1000000);
      expect(summary.periodExpense.minorUnits, 300000);
      expect(summary.periodNetFlow.minorUnits, 700000);
      expect(summary.incomeByCategory.single.category.id, 'c_inc');
      expect(summary.expenseByCategory.single.category.id, 'c_exp');
      expect(summary.dailyCashflow.length, 30);
    });

    test('computes per-client income attribution, shares, and average check across currencies', () {
      const useCase = ComputeAnalyticsUseCase();
      final now = DateTime(2026, 11, 15, 12, 0);
      final rateTable = ExchangeRateTable([
        ExchangeRate.tryParse(
          baseCode: 'USD',
          quoteCode: 'RUB',
          decimalRate: '100.00',
          updatedAt: now,
        )!,
      ]);

      final alice = Client(
        id: 'cli_a',
        name: 'Алиса',
        colorArgb: 0xFF0F766E,
        createdAt: now,
        updatedAt: now,
      );
      final bob = Client(
        id: 'cli_b',
        name: 'Борис',
        colorArgb: 0xFF1E3A8A,
        createdAt: now,
        updatedAt: now,
      );

      final summary = useCase.execute(
        baseCurrency: CurrencyCatalog.rub,
        rateTable: rateTable,
        accounts: const [],
        categories: const [],
        clients: [alice, bob],
        periodTransactions: [
          FinancialTransaction(
            id: 'tx1',
            kind: TransactionKind.income,
            accountId: 'a_rub',
            currency: CurrencyCatalog.rub,
            amountMinor: 500000, // 5 000 RUB
            categoryId: 'cat_inc_clients',
            clientId: 'cli_a',
            note: 'Алиса — Услуга 1',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
          FinancialTransaction(
            id: 'tx2',
            kind: TransactionKind.income,
            accountId: 'a_usd',
            currency: CurrencyCatalog.usd,
            amountMinor: 10000, // $100 -> 10 000 RUB
            categoryId: 'cat_inc_clients',
            clientId: 'cli_a',
            note: 'Алиса — Услуга 2',
            occurredAt: now.add(const Duration(hours: 2)),
            createdAt: now,
            updatedAt: now,
          ),
          FinancialTransaction(
            id: 'tx3',
            kind: TransactionKind.income,
            accountId: 'a_rub',
            currency: CurrencyCatalog.rub,
            amountMinor: 300000, // 3 000 RUB
            categoryId: 'cat_inc_clients',
            clientId: 'cli_b',
            note: 'Борис — Визит',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
          FinancialTransaction(
            id: 'tx4',
            kind: TransactionKind.income,
            accountId: 'a_rub',
            currency: CurrencyCatalog.rub,
            amountMinor: 200000, // 2 000 RUB non-client
            categoryId: 'cat_inc_1',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        budgets: const [],
        periodStart: DateTime(2026, 11, 1),
        periodEnd: DateTime(2026, 11, 30),
        pendingSyncCount: 0,
      );

      expect(summary.periodIncome.minorUnits, 2000000); // 20 000 RUB
      expect(summary.clientIncomeTotal.minorUnits, 1800000); // 18 000 RUB
      expect(summary.otherIncomeTotal.minorUnits, 200000); // 2 000 RUB
      expect(summary.incomeByClient.length, 2);

      final first = summary.incomeByClient.first;
      expect(first.client.id, 'cli_a');
      expect(first.amountInBase.minorUnits, 1500000); // 15 000 RUB
      expect(first.paymentCount, 2);
      expect(first.averageCheckInBase.minorUnits, 750000); // 7 500 RUB
      expect(first.percentage, closeTo(75.0, 0.01));
      expect(first.transactions.length, 2);

      final second = summary.incomeByClient[1];
      expect(second.client.id, 'cli_b');
      expect(second.amountInBase.minorUnits, 300000);
      expect(second.percentage, closeTo(15.0, 0.01));
    });
  });

  group('QuickNote strokes & schedule parser', () {
    test('encodes and decodes freehand ink strokes losslessly', () {
      const strokes = [
        NoteStroke(
          colorArgb: 0xFF0F766E,
          strokeWidth: 4.5,
          points: [
            NoteStrokePoint(0.1, 0.2),
            NoteStrokePoint(0.5, 0.65),
          ],
        ),
      ];
      final raw = encodeNoteStrokes(strokes);
      expect(raw, isNotNull);
      final decoded = decodeNoteStrokes(raw);
      expect(decoded, strokes);
      expect(encodeNoteStrokes(const []), isNull);
    });

    test('parses freehand Russian schedule text into client appointments', () {
      const parser = ParseScheduleNotesUseCase();
      const raw = '''
заметка 2500
Декабрь
1 декабр 12.00 врач 14.00 марина 17.00 олег
14 декабря 11 00 ирина
25.12 19:15 анна
29 декабря 11.00 ольга С/К
''';
      final parsed = parser.parse(
        raw,
        referenceDate: DateTime(2026, 12, 1),
      );
      expect(parsed.length, 6);
      expect(parsed[0].clientName, 'Врач');
      expect(parsed[0].isPersonal, isTrue);
      expect(parsed[0].scheduledAt, DateTime(2026, 12, 1, 12, 0));

      expect(parsed[1].clientName, 'Марина');
      expect(parsed[1].isPersonal, isFalse);
      expect(parsed[1].scheduledAt, DateTime(2026, 12, 1, 14, 0));

      expect(parsed[2].clientName, 'Олег');
      expect(parsed[3].clientName, 'Ирина');
      expect(parsed[3].scheduledAt, DateTime(2026, 12, 14, 11, 0));

      expect(parsed[4].clientName, 'Анна');
      expect(parsed[4].scheduledAt, DateTime(2026, 12, 25, 19, 15));

      expect(parsed[5].clientName, 'Ольга С/К');
      expect(parsed[5].scheduledAt, DateTime(2026, 12, 29, 11, 0));
    });
  });
}
