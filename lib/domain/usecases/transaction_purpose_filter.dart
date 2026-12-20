import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/financial_transaction.dart';

/// Returns whether a transaction belongs in a personal/business ledger view.
///
/// Transfers between accounts of different purposes are visible in both
/// views because they connect both sides. They remain transfers, not income
/// or expenses, in analytics.
bool transactionBelongsToPurpose({
  required FinancialTransaction transaction,
  required AccountPurpose purpose,
  required Map<String, AccountPurpose> accountPurposes,
}) {
  AccountPurpose purposeOf(String accountId) =>
      accountPurposes[accountId] ?? AccountPurpose.personal;

  final sourcePurpose = purposeOf(transaction.accountId);
  if (transaction.kind != TransactionKind.transfer) {
    return sourcePurpose == purpose;
  }

  final destinationId = transaction.destinationAccountId;
  if (destinationId == null) return sourcePurpose == purpose;

  return sourcePurpose == purpose || purposeOf(destinationId) == purpose;
}
