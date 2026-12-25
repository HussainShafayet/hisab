import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/bn_category_names.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/categories/data/legacy_defaults.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/domain/default_categories.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';

Category _category(int id, String name, [int? parentId]) => Category(
  id: id,
  name: name,
  type: CategoryType.expense,
  parentId: parentId,
  icon: 'restaurant',
  color: 0xFFEF5350,
  isArchived: false,
  sortOrder: id,
);

void main() {
  tearDown(() => setAppLanguage(AppLanguage.english));

  final defaults = [
    ...flattenDefaults(defaultExpenseCategories),
    ...flattenDefaults(defaultIncomeCategories),
  ];

  test('every category the app makes has a Bangla name, and no other', () {
    final made = {
      for (final entry in defaults) entry.name,
      for (final path in [...legacyExpensePaths, ...legacyIncomePaths])
        path.split(' > ').last,
      balanceAdjustmentCategoryName,
      transferFeeCategoryName,
      loanCategoryName,
      investmentCategoryName,
      investmentProfitCategoryName,
    };
    expect(made.difference(bnCategoryNames.keys.toSet()), isEmpty);
    expect(bnCategoryNames.keys.toSet().difference(made), isEmpty);
  });

  test('two different categories in one place never look the same', () {
    setAppLanguage(AppLanguage.bangla);
    for (final roots in [defaultExpenseCategories, defaultIncomeCategories]) {
      final entries = flattenDefaults(roots);
      final shown = {
        for (final e in entries)
          '${e.parentPath.join('>')}|${categoryLabel(e.name)}',
      };
      expect(shown, hasLength(entries.length));
    }
  });

  test('the name is English in English, and a typed name stays', () {
    expect(categoryLabel('Food'), 'Food');
    setAppLanguage(AppLanguage.bangla);
    expect(categoryLabel('Food'), 'খাবার');
    expect(categoryLabel('My shop 2'), 'My shop 2');
  });

  test('the path is shown in Bangla and found by both names', () {
    setAppLanguage(AppLanguage.bangla);
    final food = _category(1, 'Food');
    final fish = _category(2, 'Fish', 1);
    final byId = {1: food, 2: fish};
    expect(categoryPathLabel(fish, byId), 'খাবার › মাছ');
    expect(categoryPathNames(fish, byId), ['Food', 'Fish']);
    expect(categoryPathHas(fish, byId, 'মাছ'), isTrue);
    expect(categoryPathHas(fish, byId, 'fish'), isTrue);
    expect(categoryPathHas(fish, byId, 'bus'), isFalse);
  });
}
