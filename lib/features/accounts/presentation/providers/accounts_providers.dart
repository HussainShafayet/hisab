import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/card_dollar_history.dart';
import 'package:hishab/features/accounts/domain/card_dollars.dart';
import 'package:hishab/features/accounts/domain/credit_card.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';

final accountsRepositoryProvider = Provider<AccountsRepository>(
  (ref) => AccountsRepository(ref.watch(appDatabaseProvider)),
);

/// Accounts with balances. The argument is "include archived". `autoDispose`
/// stops listening to the database once no screen uses the provider.
final accountsProvider = StreamProvider.autoDispose
    .family<List<AccountWithBalance>, bool>(
      (ref, includeArchived) => ref
          .watch(accountsRepositoryProvider)
          .watchAccounts(includeArchived: includeArchived),
    );

/// One account, by id, for the edit form. Null if it does not exist.
final accountProvider = FutureProvider.autoDispose.family<Account?, int>(
  (ref, id) => ref.watch(accountsRepositoryProvider).getAccount(id),
);

/// The dollars spent, refunded and paid off on each credit card, with the
/// spending of the current month.
final cardDollarsProvider = StreamProvider.autoDispose<Map<int, CardDollars>>((
  ref,
) {
  final month = monthRange(ref.watchNow());
  return ref
      .watch(accountsRepositoryProvider)
      .watchCardDollars(month.start, month.end);
});

/// The entries with dollars of one credit card, oldest first.
final cardDollarHistoryProvider = StreamProvider.autoDispose
    .family<List<CardDollarEntry>, int>(
      (ref, cardId) =>
          ref.watch(accountsRepositoryProvider).watchCardDollarHistory(cardId),
    );

/// The dollar expenses and refunds of each account, for the allowances.
final dollarEntriesProvider =
    StreamProvider.autoDispose<Map<int, List<DollarEntry>>>(
      (ref) => ref.watch(accountsRepositoryProvider).watchDollarEntries(),
    );

/// Where the dollar allowance of each card stands, by account id: the cards
/// that have one (not a credit line that the bill clears). The period is the
/// one that holds today.
final dollarAllowancesProvider =
    Provider.autoDispose<Map<int, DollarAllowance>>((ref) {
      final accounts = ref.watch(accountsProvider(false)).value ?? const [];
      final entries = ref.watch(dollarEntriesProvider).value ?? const {};
      final today = ref.watchNow();
      return {
        for (final item in accounts)
          if (item.account.hasDollarAllowance)
            item.account.id: dollarAllowanceOf(
              limit: item.account.usdLimit!,
              reset: item.account.dollarReset!,
              today: today,
              entries: entries[item.account.id] ?? const [],
              endorsedOn: item.account.usdCycleStart,
              usedBefore: item.account.usdUsedBefore ?? 0,
            )!,
      };
    });

/// The credit cards that are not archived, the ones that owe most first.
final creditCardsProvider = Provider.autoDispose<List<CreditCardStatus>>(
  (ref) => creditCardsOf(
    ref.watch(accountsProvider(false)).value ?? const [],
    dollars: ref.watch(cardDollarsProvider).value ?? const {},
  ),
);

/// The accounts that have an entry.
final accountsWithEntriesProvider = FutureProvider.autoDispose<Set<int>>((ref) {
  ref.watch(dataChangesProvider);
  return ref.watch(accountsRepositoryProvider).idsWithEntries();
});
