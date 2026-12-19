import 'package:equatable/equatable.dart';

enum CategoryKind {
  expense('expense', 'Расход', 'Expense'),
  income('income', 'Доход', 'Income');

  const CategoryKind(this.storageKey, this.labelRu, this.labelEn);
  final String storageKey;
  final String labelRu;
  final String labelEn;

  String label(bool isEn) => isEn ? labelEn : labelRu;

  static CategoryKind fromKey(String key) =>
      key == 'income' ? CategoryKind.income : CategoryKind.expense;
}

class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.iconKey,
    required this.colorArgb,
    required this.isSystem,
    required this.isArchived,
    required this.sortOrder,
    this.parentId,
  });

  final String id;
  final String? parentId;
  final String name;
  final CategoryKind kind;
  final String iconKey;
  final int colorArgb;
  final bool isSystem;
  final bool isArchived;
  final int sortOrder;

  @override
  List<Object?> get props => [
        id,
        parentId,
        name,
        kind,
        iconKey,
        colorArgb,
        isSystem,
        isArchived,
        sortOrder,
      ];
}
