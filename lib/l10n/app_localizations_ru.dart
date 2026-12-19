// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Капитал';

  @override
  String get navOverview => 'Обзор';

  @override
  String get navPlanner => 'План дня';

  @override
  String get navClients => 'Клиенты';

  @override
  String get navTransactions => 'Операции';

  @override
  String get navAnalytics => 'Аналитика';

  @override
  String get navAccounts => 'Кошельки';

  @override
  String get navBudgets => 'Бюджеты';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get totalCapital => 'Общий капитал';

  @override
  String get income => 'Доходы';

  @override
  String get expenses => 'Расходы';

  @override
  String get transfer => 'Перевод';

  @override
  String get newOperation => 'Новая операция';

  @override
  String get baseCurrency => 'Базовая валюта';

  @override
  String get languageTitle => 'Язык интерфейса';

  @override
  String get languageSubtitle =>
      'Мгновенно переключает язык всех разделов приложения';

  @override
  String get resetDataTitle => 'Сбросить все данные';

  @override
  String get resetDataButton => 'Сбросить всё';

  @override
  String get resetDataSuccess => 'Все данные сброшены к чистому состоянию';
}
