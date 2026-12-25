import 'package:hishab/core/l10n/bn_category_names.dart';
import 'package:hishab/core/l10n/translator.dart';

/// The category name [name] as it is shown: in Bangla for a category the app
/// made itself, when the app is in Bangla. A name the person typed is shown as
/// it is. Only for showing: what is saved, exported and compared is the name.
String categoryLabel(String name) =>
    isBangla ? bnCategoryNames[name] ?? name : name;
