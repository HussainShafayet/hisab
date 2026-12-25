import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/features/categories/data/categories_repository.dart';
import 'package:hishab/features/categories/data/category_tidy.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_pack.dart';

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(appDatabaseProvider)),
);

/// Merges doubled categories and groups the family by person.
final categoryTidyProvider = Provider<CategoryTidy>(
  (ref) => CategoryTidy(ref.watch(appDatabaseProvider)),
);

/// All categories, income and expense, parents and sub-categories mixed. The
/// argument is "include archived".
final categoriesProvider = StreamProvider.autoDispose
    .family<List<Category>, bool>(
      (ref, includeArchived) => ref
          .watch(categoriesRepositoryProvider)
          .watchCategories(includeArchived: includeArchived),
    );

/// The Bangla names the person gave their own categories.
final ownBanglaNamesProvider = StreamProvider<Map<String, String>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchBanglaNames(),
);

/// How many default categories this install is missing, for the "add the
/// Bangladesh categories" row on the Categories screen.
final missingDefaultCountProvider = Provider.autoDispose<int>(
  (ref) =>
      missingDefaults(ref.watch(categoriesProvider(true)).value ?? const [])
          .length,
);

/// The photo of a photo category icon, by its id. Photos never change, so it
/// is kept once read.
final categoryPhotoProvider = FutureProvider.family<Uint8List?, int>(
  (ref, id) => ref.watch(categoriesRepositoryProvider).iconPhoto(id),
);
