// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kapital';

  @override
  String get navOverview => 'Overview';

  @override
  String get navPlanner => 'Planner';

  @override
  String get navClients => 'Clients';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navAccounts => 'Wallets';

  @override
  String get navBudgets => 'Budgets';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get totalCapital => 'Total Net Worth';

  @override
  String get income => 'Income';

  @override
  String get expenses => 'Expenses';

  @override
  String get transfer => 'Transfer';

  @override
  String get newOperation => 'New Entry';

  @override
  String get baseCurrency => 'Base Currency';

  @override
  String get languageTitle => 'App Language';

  @override
  String get languageSubtitle =>
      'Switches the language across all screens immediately';

  @override
  String get resetDataTitle => 'Reset All Data';

  @override
  String get resetDataButton => 'Reset All';

  @override
  String get resetDataSuccess => 'All data has been reset to a clean state';
}
