import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/domain/use_cases/client_contact_links.dart';
import 'package:kapital/domain/use_cases/compute_analytics_use_case.dart';
import 'package:kapital/domain/use_cases/free_slots_use_case.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
  });

  group('ClientContactHelper', () {
    test('parses Russian phone numbers into tel, WhatsApp, and Telegram URIs', () {
      final links = ClientContactHelper.parse('8 (999) 123-45-67');
      expect(links.hasAny, isTrue);
      expect(links.normalizedPhone, '+79991234567');
      expect(links.telUri.toString(), 'tel:+79991234567');
      expect(links.whatsappUri.toString(), 'https://wa.me/79991234567');
      expect(links.telegramUri.toString(), 'https://t.me/+79991234567');
    });

    test('parses Telegram handles without mistaking handle digits for a phone', () {
      final links = ClientContactHelper.parse('@anna_19991234');
      expect(links.telegramHandle, 'anna_19991234');
      expect(links.telegramUri.toString(), 'https://t.me/anna_19991234');
      expect(links.telUri, isNull);
      expect(links.whatsappUri, isNull);
    });

    test('detects case-insensitive name and normalized phone duplicates', () {
      final now = DateTime.utc(2026, 12, 20);
      final clients = [
        Client(
          id: 'c1',
          name: 'Ульяна',
          phone: '+7 999 111-22-33',
          colorArgb: 0xFF0F766E,
          createdAt: now,
          updatedAt: now,
        ),
        Client(
          id: 'c2',
          name: 'Мария',
          phone: '@maria_nails',
          colorArgb: 0xFF0F766E,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      expect(
        ClientContactHelper.findDuplicateClient(
          clients: clients,
          name: '  ульяна ',
        )?.id,
        'c1',
      );
      expect(
        ClientContactHelper.findDuplicateClient(
          clients: clients,
          name: 'Новое имя',
          phone: '89991112233',
        )?.id,
        'c1',
      );
      expect(
        ClientContactHelper.findDuplicateClient(
          clients: clients,
          name: 'Другая',
          phone: 't.me/MARIA_NAILS',
        )?.id,
        'c2',
      );
      expect(
        ClientContactHelper.findDuplicateClient(
          clients: clients,
          name: 'Ульяна',
          excludeClientId: 'c1',
        ),
        isNull,
      );
    });
  });

  group('FreeSlotsUseCase', () {
    test('respects 2/2 shift off-days, existing bookings, and past hours', () {
      const useCase = FreeSlotsUseCase();
      final schedule = WorkScheduleConfig(
        enabled: true,
        workDays: 2,
        offDays: 2,
        anchorDate: DateTime(2026, 12, 21), // Dec 21-22 work, Dec 23-24 off
      );
      final now = DateTime(2026, 12, 21, 11, 30);
      final appointments = [
        ClientAppointment(
          id: 'a1',
          clientId: 'c1',
          serviceTitle: 'Маникюр',
          scheduledAt: DateTime(2026, 12, 21, 12, 0),
          durationMinutes: 90, // blocks 12:00 and 13:00
          priceMinor: 250000,
          currency: CurrencyCatalog.rub,
          status: AppointmentStatus.scheduled,
          createdAt: now,
          updatedAt: now,
        ),
        ClientAppointment(
          id: 'a2',
          clientId: 'c1',
          serviceTitle: 'Отменено',
          scheduledAt: DateTime(2026, 12, 21, 14, 0),
          durationMinutes: 60,
          priceMinor: 250000,
          currency: CurrencyCatalog.rub,
          status: AppointmentStatus.cancelled, // must NOT block 14:00
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final days = useCase.computeFreeDays(
        startDate: DateTime(2026, 12, 21),
        schedule: schedule,
        appointments: appointments,
        now: now,
        daysCount: 4,
        workStartHour: 10,
        workEndHour: 16,
      );

      // Only Dec 21 and Dec 22 should be returned (Dec 23-24 are off days)
      expect(days.map((d) => d.date.day).toList(), [21, 22]);
      // On Dec 21 (now=11:30): 10:00, 11:00 past; 12:00, 13:00 booked; 14:00 & 15:00 free
      expect(
        days.first.slots.map((s) => s.hour).toList(),
        [14, 15],
      );

      final messageRu = useCase.formatShareMessage(days, isEn: false);
      expect(messageRu, contains('14:00, 15:00'));
      expect(messageRu, contains('Свободные окна'));
    });
  });

  group('ComputeBusinessTaxUseCase', () {
    test('calculates integer-exact NPD tax and net profit', () {
      const useCase = ComputeBusinessTaxUseCase();
      final result = useCase.execute(
        grossRevenue: const Money(minorUnits: 10000000, currency: CurrencyCatalog.rub), // 100 000 ₽
        businessExpenses: const Money(minorUnits: 1500000, currency: CurrencyCatalog.rub), // 15 000 ₽
        taxRateBps: 400, // 4%
      );
      expect(result.estimatedTax.minorUnits, 400000); // 4 000 ₽
      expect(result.netProfitBeforeTax.minorUnits, 8500000); // 85 000 ₽
      expect(result.netProfitAfterTax.minorUnits, 8100000); // 81 000 ₽
      expect(result.formattedRatePercent, '4%');
    });
  });

  group('Purpose-aware budgets in ComputeAnalyticsUseCase', () {
    test('tracks personal, business, and all-account budgets independently', () {
      const analytics = ComputeAnalyticsUseCase();
      final now = DateTime.utc(2026, 12, 20);
      final personalAcc = Account(
        id: 'acc_personal',
        name: 'Личная',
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
      );
      final businessAcc = Account(
        id: 'acc_business',
        name: 'Бизнес',
        type: AccountType.card,
        currency: CurrencyCatalog.rub,
        initialBalanceMinor: 500000,
        cachedBalanceMinor: 500000,
        iconKey: 'card',
        colorArgb: 0xFF0F766E,
        includeInTotal: true,
        isArchived: false,
        sortOrder: 1,
        createdAt: now,
        updatedAt: now,
      );
      const cat = Category(
        id: 'cat_1',
        name: 'Расход',
        kind: CategoryKind.expense,
        iconKey: 'more',
        colorArgb: 0xFF78909C,
        isSystem: true,
        isArchived: false,
        sortOrder: 0,
      );
      final txs = [
        FinancialTransaction(
          id: 't1',
          kind: TransactionKind.expense,
          accountId: personalAcc.id,
          currency: CurrencyCatalog.rub,
          amountMinor: 100000, // 1 000 ₽ personal
          categoryId: cat.id,
          occurredAt: DateTime.utc(2026, 12, 10),
          createdAt: now,
          updatedAt: now,
        ),
        FinancialTransaction(
          id: 't2',
          kind: TransactionKind.expense,
          accountId: businessAcc.id,
          currency: CurrencyCatalog.rub,
          amountMinor: 350000, // 3 500 ₽ business
          categoryId: cat.id,
          occurredAt: DateTime.utc(2026, 12, 11),
          createdAt: now,
          updatedAt: now,
        ),
      ];
      final budgets = [
        Budget(
          id: 'b_all',
          limitAmountMinor: 500000,
          currency: CurrencyCatalog.rub,
          carryOver: false,
          updatedAt: now,
        ),
        Budget(
          id: 'b_personal',
          limitAmountMinor: 200000,
          currency: CurrencyCatalog.rub,
          carryOver: false,
          updatedAt: now,
        ),
        Budget(
          id: 'b_business',
          limitAmountMinor: 400000,
          currency: CurrencyCatalog.rub,
          carryOver: false,
          updatedAt: now,
        ),
      ];

      final summary = analytics.execute(
        baseCurrency: CurrencyCatalog.rub,
        rateTable: const ExchangeRateTable([]),
        accounts: [personalAcc, businessAcc],
        categories: const [cat],
        periodTransactions: txs,
        budgets: budgets,
        periodStart: DateTime(2026, 12, 1),
        periodEnd: DateTime(2026, 12, 31),
        pendingSyncCount: 0,
        accountPurposes: const {
          'acc_personal': AccountPurpose.personal,
          'acc_business': AccountPurpose.business,
        },
        budgetScopes: const {
          'b_all': BudgetScope.all,
          'b_personal': BudgetScope.personal,
          'b_business': BudgetScope.business,
        },
      );

      final byId = {for (final b in summary.budgetStatuses) b.budget.id: b};
      expect(byId['b_all']!.spentInBase.minorUnits, 450000);
      expect(byId['b_personal']!.spentInBase.minorUnits, 100000);
      expect(byId['b_business']!.spentInBase.minorUnits, 350000);
    });
  });
}
