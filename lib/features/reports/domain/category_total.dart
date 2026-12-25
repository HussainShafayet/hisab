import 'package:hishab/features/categories/domain/category_label.dart';

/// What was spent in one top-level category (its sub-categories included).
class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.color,
    required this.total,
  });

  final int categoryId;
  final String name;

  /// [name] as it is shown, see `categoryLabel`.
  String get label => categoryLabel(name);

  /// Material icon key.
  final String icon;

  /// ARGB value.
  final int color;

  /// In poisha.
  final int total;
}
