import 'package:hishab/core/l10n/bn_category_names.dart';
import 'package:hishab/core/l10n/bn_common_category_names.dart';
import 'package:hishab/core/l10n/translator.dart';

/// How a name is looked up: `street  food` and `Street Food` are the same.
String _lookup(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

final Map<String, String> _byLookup = {
  ...bnCommonCategoryNames,
  for (final MapEntry(:key, :value) in bnCategoryNames.entries)
    _lookup(key): value,
};

/// The Bangla of the category name [name] when the app knows it: a category
/// the app made itself, or a common name someone gave their own. Upper and
/// lower case do not matter.
String? banglaCategoryName(String name) =>
    bnCategoryNames[name] ?? _byLookup[_lookup(name)];

/// The category name [name] as it is shown: in Bangla when the app is in
/// Bangla and knows the name (see [banglaCategoryName]), otherwise as it was
/// typed. Only for showing: what is saved, exported and compared is the name.
String categoryLabel(String name) =>
    isBangla ? banglaCategoryName(name) ?? name : name;
