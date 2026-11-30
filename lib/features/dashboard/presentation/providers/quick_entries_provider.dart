import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/dashboard/domain/quick_entries.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';

/// The expenses Home offers to write with one tap.
final quickEntriesProvider = FutureProvider.autoDispose<List<QuickEntry>>((
  ref,
) async {
  ref.watch(dataChangesProvider);
  final accounts = ref.watch(accountsProvider(false)).value ?? const [];
  final categories = ref.watch(categoriesProvider(false)).value ?? const [];
  final today = dateOnly(ref.read(clockProvider)());
  final items = await ref
      .read(transactionsRepositoryProvider)
      .getBetween(
        DateTime(today.year, today.month, today.day - quickEntryDays),
        DateTime(today.year, today.month, today.day + 1),
      );
  return quickEntriesOf(
    items,
    today: today,
    accounts: {for (final a in accounts) a.account.id},
    categories: {for (final c in categories) c.id},
  );
});
