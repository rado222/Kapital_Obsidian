import 'package:flutter/material.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/l10n/app_localizations.dart';

/// Concise localization helpers avoiding duplicated language checks across widgets.
extension AppL10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  bool get isEn => Localizations.localeOf(this).languageCode == 'en';
  String get dateLocale => isEn ? 'en_US' : 'ru_RU';
  String tr(String ru, String en) => isEn ? en : ru;
}

const Map<String, (String ru, String en)> _systemCategoryNames = {
  'cat_exp_1': ('Продукты', 'Groceries'),
  'cat_exp_2': ('Кафе и рестораны', 'Dining & Cafes'),
  'cat_exp_3': ('Транспорт и такси', 'Transport & Taxi'),
  'cat_exp_4': ('Жильё и ЖКХ', 'Housing & Utilities'),
  'cat_exp_5': ('Покупки и одежда', 'Shopping & Clothes'),
  'cat_exp_6': ('Здоровье и аптеки', 'Health & Pharmacy'),
  'cat_exp_7': ('Подписки и связь', 'Subscriptions & Mobile'),
  'cat_exp_8': ('Развлечения и отдых', 'Leisure & Entertainment'),
  'cat_inc_clients': ('Оплата от клиентов', 'Client Payments'),
  'cat_inc_1': ('Зарплата', 'Salary'),
  'cat_inc_2': ('Бизнес и фриланс', 'Business & Freelance'),
  'cat_inc_3': ('Инвестиции и вклады', 'Investments & Interest'),
  'cat_inc_4': ('Подарки и кэшбэк', 'Gifts & Cashback'),
  'uncategorized': ('Прочее', 'Other'),
  'uncategorized_inc': ('Прочие доходы', 'Other Income'),
};

/// Returns localized display name for seeded system categories while preserving custom names.
String localizedCategoryName(BuildContext context, Category category) {
  final entry = _systemCategoryNames[category.id];
  if (entry == null) return category.name;
  return context.isEn ? entry.$2 : entry.$1;
}
