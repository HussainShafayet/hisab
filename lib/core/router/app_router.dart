import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/router/app_shell.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/widgets/readable_width.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/core/widgets/tab_fade.dart';
import 'package:hishab/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/account_form_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/balance_audit_screen.dart';
import 'package:hishab/features/accounts/presentation/screens/opening_balances_screen.dart';
import 'package:hishab/features/backup/presentation/screens/backup_screen.dart';
import 'package:hishab/features/backup/presentation/screens/csv_import_screen.dart';
import 'package:hishab/features/bazar/presentation/screens/bazar_prices_screen.dart';
import 'package:hishab/features/bazar/presentation/screens/bazar_screen.dart';
import 'package:hishab/features/budget/presentation/screens/budget_screen.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/presentation/screens/categories_screen.dart';
import 'package:hishab/features/categories/presentation/screens/category_form_screen.dart';
import 'package:hishab/features/challenges/presentation/screens/challenge_form_screen.dart';
import 'package:hishab/features/challenges/presentation/screens/challenges_screen.dart';
import 'package:hishab/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:hishab/features/data_check/presentation/screens/data_check_screen.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/presentation/screens/debt_detail_screen.dart';
import 'package:hishab/features/debts/presentation/screens/debt_form_screen.dart';
import 'package:hishab/features/debts/presentation/screens/debts_screen.dart';
import 'package:hishab/features/debts/presentation/screens/person_debts_screen.dart';
import 'package:hishab/features/debts/presentation/screens/split_bill_screen.dart';
import 'package:hishab/features/fun/presentation/screens/badges_screen.dart';
import 'package:hishab/features/fun/presentation/screens/wrapped_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goal_categories_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goal_detail_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goal_form_screen.dart';
import 'package:hishab/features/goals/presentation/screens/goals_screen.dart';
import 'package:hishab/features/help/presentation/screens/guide_topic_screen.dart';
import 'package:hishab/features/help/presentation/screens/help_screen.dart';
import 'package:hishab/features/insights/presentation/screens/insights_screen.dart';
import 'package:hishab/features/investments/presentation/screens/investment_detail_screen.dart';
import 'package:hishab/features/investments/presentation/screens/investment_form_screen.dart';
import 'package:hishab/features/investments/presentation/screens/investments_screen.dart';
import 'package:hishab/features/metals/presentation/screens/metals_screen.dart';
import 'package:hishab/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:hishab/features/recurring/presentation/screens/recurring_form_screen.dart';
import 'package:hishab/features/recurring/presentation/screens/recurring_screen.dart';
import 'package:hishab/features/reports/presentation/screens/reports_screen.dart';
import 'package:hishab/features/search/presentation/screens/global_search_screen.dart';
import 'package:hishab/features/settings/presentation/screens/alert_sounds_screen.dart';
import 'package:hishab/features/settings/presentation/screens/more_screen.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';
import 'package:hishab/features/tags/presentation/screens/tag_detail_screen.dart';
import 'package:hishab/features/tags/presentation/screens/tags_screen.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/open_entries.dart';
import 'package:hishab/features/transactions/presentation/screens/add_several_screen.dart';
import 'package:hishab/features/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:hishab/features/transactions/presentation/screens/transactions_screen.dart';
import 'package:hishab/features/whats_new/presentation/whats_new_screen.dart';
import 'package:hishab/features/zakat/presentation/screens/zakat_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

int? _idOf(GoRouterState state) =>
    int.tryParse(state.pathParameters['id'] ?? '');

class _InvalidIdScreen extends StatelessWidget {
  const _InvalidIdScreen(this.what);

  final String what;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ErrorView(
        message: tr('That is not a valid {what}.', {'what': tr(what)}),
      ),
    );
  }
}

/// A screen as a Material page, so it moves as the theme says. A [wide] one
/// takes the whole width of a tablet.
///
/// go_router looks for the `MaterialApp` of the material_ui package, does not
/// see Flutter's, and would show every screen without a transition, so the
/// page is made here.
Page<void> _page(GoRouterState state, Widget screen, {bool wide = false}) {
  final name = state.name ?? state.path;
  final id = state.pageKey.value;
  return wide
      ? WidePage<void>(
          key: state.pageKey,
          name: name,
          restorationId: id,
          child: screen,
        )
      : MaterialPage<void>(
          key: state.pageKey,
          name: name,
          restorationId: id,
          child: screen,
        );
}

class _Route extends GoRoute {
  _Route({
    required super.path,
    required GoRouterWidgetBuilder builder,
    super.parentNavigatorKey,
    super.routes,
    bool wide = false,
  }) : super(
         pageBuilder: (context, state) =>
             _page(state, builder(context, state), wide: wide),
       );
}

/// The app's [GoRouter], exposed as a Riverpod provider so tests can
/// override it and so it is disposed together with the [ProviderScope].
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      // The five bottom-navigation tabs. Each branch has its own back stack.
      StatefulShellRoute(
        // Like an indexed stack (every tab kept), but a tab fades in.
        navigatorContainerBuilder: (context, navigationShell, children) =>
            TabFade(index: navigationShell.currentIndex, children: children),
        pageBuilder: (context, state, navigationShell) => _page(
          state,
          AppShell(navigationShell: navigationShell),
          wide: true,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              _Route(
                path: AppRoutes.home,
                wide: true,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _Route(
                path: AppRoutes.transactions,
                wide: true,
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _Route(
                path: AppRoutes.budget,
                wide: true,
                builder: (context, state) => const BudgetScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _Route(
                path: AppRoutes.reports,
                wide: true,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _Route(
                path: AppRoutes.more,
                builder: (context, state) => const MoreScreen(),
                routes: [
                  // Child paths are relative: 'accounts' => /more/accounts.
                  // These open on the root navigator, so they cover the
                  // bottom bar and the global "Add" button.
                  _Route(
                    path: 'accounts',
                    parentNavigatorKey: _rootNavigatorKey,
                    wide: true,
                    builder: (context, state) => const AccountsScreen(),
                    routes: [
                      // 'new' and 'start' come before ':id' so they are not read
                      // as an id.
                      _Route(
                        path: 'start',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const OpeningBalancesScreen(),
                      ),
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const AccountFormScreen(),
                      ),
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('account')
                              : AccountFormScreen(accountId: id);
                        },
                        routes: [
                          _Route(
                            path: 'audit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('account')
                                  : BalanceAuditScreen(accountId: id);
                            },
                          ),
                          _Route(
                            path: 'details',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('account')
                                  : AccountDetailScreen(accountId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  _Route(
                    path: 'whats-new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const WhatsNewScreen(),
                  ),
                  _Route(
                    path: 'zakat',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ZakatScreen(),
                  ),
                  _Route(
                    path: 'wrapped',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => WrappedScreen(
                      month: DateTime.tryParse(
                        '${state.uri.queryParameters['month'] ?? ''}-01',
                      ),
                    ),
                  ),
                  _Route(
                    path: 'insights',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const InsightsScreen(),
                  ),
                  _Route(
                    path: 'badges',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const BadgesScreen(),
                  ),
                  _Route(
                    path: 'metals',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const MetalsScreen(),
                  ),
                  _Route(
                    path: 'help',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const HelpScreen(),
                    routes: [
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => GuideTopicScreen(
                          topicId: state.pathParameters['id'] ?? '',
                        ),
                      ),
                    ],
                  ),
                  _Route(
                    path: 'bazar',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const BazarScreen(),
                    routes: [
                      _Route(
                        path: 'prices',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const BazarPricesScreen(),
                      ),
                    ],
                  ),
                  _Route(
                    path: 'tags',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const TagsScreen(),
                    routes: [
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('tag')
                              : TagDetailScreen(tagId: id);
                        },
                      ),
                    ],
                  ),
                  _Route(
                    path: 'challenges',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ChallengesScreen(),
                    routes: [
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => ChallengeFormScreen(
                          preset: state.uri.queryParameters['preset'],
                        ),
                      ),
                      _Route(
                        path: ':id/edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('challenge')
                              : ChallengeFormScreen(challengeId: id);
                        },
                      ),
                    ],
                  ),
                  _Route(
                    path: 'notifications',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const NotificationsScreen(),
                  ),
                  _Route(
                    path: 'investments',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const InvestmentsScreen(),
                    routes: [
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const InvestmentFormScreen(),
                      ),
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('investment')
                              : InvestmentDetailScreen(investmentId: id);
                        },
                        routes: [
                          _Route(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('investment')
                                  : InvestmentFormScreen(investmentId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  _Route(
                    path: 'goals',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const GoalsScreen(),
                    routes: [
                      _Route(
                        path: 'categories',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const GoalCategoriesScreen(),
                      ),
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final query = state.uri.queryParameters;
                          final day = DateTime.tryParse(query['day'] ?? '');
                          return GoalFormScreen(
                            prefillName: query['name'],
                            prefillDay: day == null ? null : dateOnly(day),
                            prefillIcon: query['icon'],
                          );
                        },
                      ),
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('goal')
                              : GoalDetailScreen(goalId: id);
                        },
                        routes: [
                          _Route(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('goal')
                                  : GoalFormScreen(goalId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  _Route(
                    path: 'recurring',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const RecurringScreen(),
                    routes: [
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            const RecurringFormScreen(),
                      ),
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('recurring item')
                              : RecurringFormScreen(ruleId: id);
                        },
                      ),
                    ],
                  ),
                  _Route(
                    path: 'debts',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const DebtsScreen(),
                    routes: [
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => DebtFormScreen(
                          initialPerson: state.uri.queryParameters['person'],
                          initialDirection: DebtDirection.values
                              .where(
                                (d) =>
                                    d.name ==
                                    state.uri.queryParameters['direction'],
                              )
                              .firstOrNull,
                        ),
                      ),
                      // Before ':id', which would take "split" for an id.
                      _Route(
                        path: 'split',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const SplitBillScreen(),
                      ),
                      // Before ':id', which would take "person" for an id.
                      _Route(
                        path: 'person',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => PersonDebtsScreen(
                          name: state.uri.queryParameters['name'] ?? '',
                        ),
                      ),
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('loan')
                              : DebtDetailScreen(debtId: id);
                        },
                        routes: [
                          _Route(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final id = _idOf(state);
                              return id == null
                                  ? const _InvalidIdScreen('loan')
                                  : DebtFormScreen(debtId: id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  _Route(
                    path: 'categories',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const CategoriesScreen(),
                    routes: [
                      _Route(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => CategoryFormScreen(
                          initialType: CategoryType.values
                              .asNameMap()[state.uri.queryParameters['type']],
                          initialParentId: int.tryParse(
                            state.uri.queryParameters['parent'] ?? '',
                          ),
                        ),
                      ),
                      _Route(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final id = _idOf(state);
                          return id == null
                              ? const _InvalidIdScreen('category')
                              : CategoryFormScreen(categoryId: id);
                        },
                      ),
                    ],
                  ),
                  _Route(
                    path: 'backup',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const BackupScreen(),
                    routes: [
                      _Route(
                        path: 'import-csv',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const CsvImportScreen(),
                      ),
                    ],
                  ),
                  _Route(
                    path: 'data-check',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const DataCheckScreen(),
                  ),
                  _Route(
                    path: 'settings',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const SettingsScreen(),
                    routes: [
                      _Route(
                        path: 'alerts',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const AlertSoundsScreen(),
                      ),
                      _Route(
                        path: 'page/:page',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => SettingsScreen(
                          // An unknown name shows the menu.
                          page: SettingsPage.values
                              .asNameMap()[state.pathParameters['page']],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Outside the shell, so they open full screen above the bottom bar.
      _Route(
        path: AppRoutes.addTransaction,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => TransactionFormScreen(
          duplicateId: int.tryParse(
            state.uri.queryParameters['duplicate'] ?? '',
          ),
          payCardId: int.tryParse(state.uri.queryParameters['payCard'] ?? ''),
          payAmount: int.tryParse(state.uri.queryParameters['amount'] ?? ''),
          payUsd: int.tryParse(state.uri.queryParameters['usd'] ?? ''),
          prefillAmount: int.tryParse(
            state.uri.queryParameters['prefillAmount'] ?? '',
          ),
          prefillNote: state.uri.queryParameters['prefillNote'],
          startAccountId: int.tryParse(
            state.uri.queryParameters['account'] ?? '',
          ),
          startCategoryId: int.tryParse(
            state.uri.queryParameters['category'] ?? '',
          ),
          suggestCategory: state.uri.queryParameters['suggestCategory'],
          startType: TransactionType.values
              .asNameMap()[state.uri.queryParameters['type']],
        ),
      ),
      _Route(
        path: AppRoutes.search,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GlobalSearchScreen(),
      ),
      _Route(
        path: AppRoutes.entries,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final args = state.extra;
          return args is FilteredEntriesArgs
              ? TransactionsScreen(
                  initialFilter: args.filter,
                  title: args.title,
                )
              : TransactionsScreen(
                  startSelecting: state.uri.queryParameters['select'] == '1',
                );
        },
      ),
      _Route(
        path: AppRoutes.addSeveral,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final start = state.extra;
          return AddSeveralScreen(
            start: start is AddSeveralStart ? start : null,
          );
        },
      ),
      _Route(
        path: '/transaction/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = _idOf(state);
          return id == null
              ? const _InvalidIdScreen('transaction')
              : TransactionFormScreen(editId: id);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
