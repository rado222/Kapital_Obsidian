import 'package:flutter_test/flutter_test.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/use_cases/transaction_purpose_filter.dart';

void main() {
  final now = DateTime.utc(2026, 12, 20);

  FinancialTransaction transaction({
    required TransactionKind kind,
    required String accountId,
    String? destinationAccountId,
  }) {
    return FinancialTransaction(
      id: 'tx-1',
      kind: kind,
      accountId: accountId,
      destinationAccountId: destinationAccountId,
      currency: CurrencyCatalog.rub,
      amountMinor: 12500,
      occurredAt: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  const purposes = <String, AccountPurpose>{
    'personal-wallet': AccountPurpose.personal,
    'business-wallet': AccountPurpose.business,
    'another-business-wallet': AccountPurpose.business,
  };

  test('income and expense are classified by their source account', () {
    final income = transaction(
      kind: TransactionKind.income,
      accountId: 'business-wallet',
    );

    expect(
      transactionBelongsToPurpose(
        transaction: income,
        purpose: AccountPurpose.business,
        accountPurposes: purposes,
      ),
      isTrue,
    );
    expect(
      transactionBelongsToPurpose(
        transaction: income,
        purpose: AccountPurpose.personal,
        accountPurposes: purposes,
      ),
      isFalse,
    );
  });

  test('a transfer between personal and business wallets appears in both views', () {
    final transfer = transaction(
      kind: TransactionKind.transfer,
      accountId: 'personal-wallet',
      destinationAccountId: 'business-wallet',
    );

    for (final purpose in AccountPurpose.values) {
      expect(
        transactionBelongsToPurpose(
          transaction: transfer,
          purpose: purpose,
          accountPurposes: purposes,
        ),
        isTrue,
      );
    }
  });

  test('a transfer within one purpose appears only in that purpose view', () {
    final transfer = transaction(
      kind: TransactionKind.transfer,
      accountId: 'business-wallet',
      destinationAccountId: 'another-business-wallet',
    );

    expect(
      transactionBelongsToPurpose(
        transaction: transfer,
        purpose: AccountPurpose.business,
        accountPurposes: purposes,
      ),
      isTrue,
    );
    expect(
      transactionBelongsToPurpose(
        transaction: transfer,
        purpose: AccountPurpose.personal,
        accountPurposes: purposes,
      ),
      isFalse,
    );
  });

  test('accounts without a saved purpose retain the legacy personal default', () {
    final income = transaction(
      kind: TransactionKind.income,
      accountId: 'legacy-wallet',
    );

    expect(
      transactionBelongsToPurpose(
        transaction: income,
        purpose: AccountPurpose.personal,
        accountPurposes: purposes,
      ),
      isTrue,
    );
    expect(
      transactionBelongsToPurpose(
        transaction: income,
        purpose: AccountPurpose.business,
        accountPurposes: purposes,
      ),
      isFalse,
    );
  });
}
