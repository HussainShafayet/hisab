import 'dart:convert';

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

/// The setting that keeps the Bangla names the person gave their own
/// categories, as JSON from the looked-up name to its Bangla. It is one of the
/// person's choices, so it goes along in a backup.
const ownBanglaNamesKey = 'category_names_bn';

Map<String, String> _own = const {};

/// The Bangla names in use now, by looked-up name. Plain state like the
/// language, for the same reason: labels are made where there is no context.
Map<String, String> get ownBanglaNames => _own;

void setOwnBanglaNames(Map<String, String> names) =>
    _own = Map.unmodifiable(names);

/// The names in the saved setting [text]; nothing when it cannot be read.
Map<String, String> parseOwnBanglaNames(String? text) {
  if (text == null) return const {};
  try {
    final decoded = jsonDecode(text);
    if (decoded is! Map) return const {};
    return {
      for (final MapEntry(:key, :value) in decoded.entries)
        if (key is String && value is String && value.trim().isNotEmpty)
          _lookup(key): value.trim(),
    };
  } on FormatException {
    return const {};
  }
}

/// [names] with [name] called [bangla], or without it when that is empty.
Map<String, String> withOwnBanglaName(
  Map<String, String> names,
  String name,
  String bangla,
) =>
    {...names, _lookup(name): bangla.trim()}
      ..removeWhere((_, value) => value.isEmpty);

/// The Bangla the person gave the category name [name], if any.
String? ownBanglaName(String name) => _own[_lookup(name)];

/// The Bangla the app itself knows for the category name [name]: a category
/// the app made, or a common name someone gave their own. Upper and lower case
/// do not matter.
String? knownBanglaName(String name) =>
    bnCategoryNames[name] ?? _byLookup[_lookup(name)];

/// The Bangla of the category name [name]: the person's own words first, then
/// what the app knows.
String? banglaCategoryName(String name) =>
    ownBanglaName(name) ?? knownBanglaName(name);

/// The category name [name] as it is shown: in Bangla when the app is in
/// Bangla and there is a Bangla name (see [banglaCategoryName]), otherwise as
/// it was typed. Only for showing: what is saved, exported and compared is the
/// name.
String categoryLabel(String name) =>
    isBangla ? banglaCategoryName(name) ?? name : name;
