import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/widgets/wide_columns.dart';
import 'package:hishab/features/challenges/presentation/widgets/challenge_home_card.dart';
import 'package:hishab/features/fun/presentation/widgets/takka_card.dart';
import 'package:hishab/features/fun/domain/quips.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/domain/overdrawn.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/budget/domain/safe_to_spend.dart';
import 'package:hishab/features/dashboard/domain/dashboard_data.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/dashboard/domain/money_lasts.dart';
import 'package:hishab/features/dashboard/domain/home_layout.dart';
import 'package:hishab/features/dashboard/presentation/providers/home_layout_providers.dart';
import 'package:hishab/features/dashboard/presentation/widgets/attention_section.dart';
import 'package:hishab/features/dashboard/presentation/widgets/customize_home_sheet.dart';
import 'package:hishab/features/dashboard/presentation/widgets/setup_checklist_card.dart';
import 'package:hishab/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:hishab/features/dashboard/presentation/widgets/dashboard_cards.dart';
import 'package:hishab/features/dashboard/presentation/widgets/money_lasts_card.dart';
import 'package:hishab/features/dashboard/presentation/widgets/safe_to_spend_card.dart';
import 'package:hishab/features/dashboard/presentation/widgets/home_hero.dart';
import 'package:hishab/features/dashboard/presentation/widgets/home_more_section.dart';
import 'package:hishab/features/dashboard/presentation/widgets/quick_entry_row.dart';
import 'package:hishab/features/dashboard/presentation/widgets/home_shortcuts.dart';
import 'package:hishab/features/fun/presentation/widgets/regret_meter_card.dart';
import 'package:hishab/features/fun/presentation/widgets/streak_card.dart';
import 'package:hishab/features/fun/presentation/widgets/wrapped_home_card.dart';
import 'package:hishab/features/goals/presentation/widgets/festival_home_card.dart';
import 'package:hishab/features/debts/presentation/widgets/loans_home_card.dart';
import 'package:hishab/features/insights/presentation/widgets/insights_card.dart';
import 'package:hishab/features/investments/presentation/widgets/investments_home_card.dart';
import 'package:hishab/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:hishab/features/recurring/presentation/providers/recurring_providers.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/help/presentation/widgets/welcome_card.dart';
import 'package:hishab/features/whats_new/presentation/whats_new_card.dart';

/// The Home tab: where the money stands this month at a glance.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Home')),
        actions: [
          IconButton(
            key: const ValueKey('home-search'),
            tooltip: tr('Search everything'),
            icon: const Icon(Icons.search),
            onPressed: () => context.push(AppRoutes.search),
          ),
          const NotificationBell(),
          const HelpButton('home'),
          IconButton(
            key: const ValueKey('home-customize'),
            tooltip: tr('Choose what Home shows'),
            icon: const Icon(Icons.tune),
            onPressed: () => showCustomizeHome(context),
          ),
        ],
      ),
      body: dashboard.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: describeError(error),
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (data) => _DashboardContent(data: data),
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watchNow();
    final totals = data.monthTotals;
    final budget = data.overallBudget;
    final safeToSpend = safeToSpendOf(
      budget: budget?.limit,
      spentThisMonth: budget?.spent ?? 0,
      spentToday: data.todayExpense,
      rules: ref.watch(recurringRulesProvider).value ?? const [],
      today: now,
    );

    final moneyLasts = moneyLastsOf(
      balance: data.totalBalance,
      spent: data.recentSpent,
      historyDays: data.historyDays,
      today: now,
      rules: ref.watch(recurringRulesProvider).value ?? const [],
    );

    final accounts =
        ref.watch(accountsProvider(false)).value ??
        const <AccountWithBalance>[];
    final quipInputs = QuipInputs(
      now: now,
      overdrawnCount: overdrawnAccounts(accounts).length,
      budgetPercent: budget?.progress.percent,
      spentToday: data.todayExpense,
    );

    final hidden = ref.watch(homeHiddenProvider).value ?? const <HomeSection>{};
    // What the mode offers, and what the person has not put away.
    final features = ref.watch(featuresProvider);
    // Before the first entry there is nothing to sum up: the cards that would
    // stand empty wait, and what to do first comes right under the wallets.
    final isNew = ref.watch(hasNoEntriesProvider).value ?? false;
    bool shows(HomeSection section) =>
        !hidden.contains(section) &&
        section.isOffered(features) &&
        !(isNew && section.needsEntries);

    // What matters first: where the money stands, how the month goes, and
    // what can be spent. What needs doing comes after.
    final first = <Widget>[
      HomeHeroCard(
        balance: data.totalBalance,
        totals: totals,
        budget: data.overallBudget,
        dailyExpense: data.dailyExpense,
        month: data.month,
      ),
      const WhatsNewCard(),
      TakkaCard(inputs: quipInputs),
      const WalletStrip(),
      // Above the long card, so a tap reaches them without scrolling.
      if (shows(HomeSection.quick)) const QuickEntryRow(),
      // Without a budget it only invites to set one, and for a new person the
      // setup list does that already.
      if (shows(HomeSection.safeToSpend) && !(isNew && budget == null))
        SafeToSpendCard(
          figures: safeToSpend,
          totalBalance: data.totalBalance,
          canAfford: features.contains(AppFeature.budgetExtras),
        ),
      if (shows(HomeSection.moneyLasts))
        MoneyLastsCard(figures: moneyLasts, today: now),
    ];
    final cards = _arriving([
      ...first,
      const AttentionSection(),
      const WelcomeCard(),
      const SetupChecklistCard(),
      if (features.contains(AppFeature.wrapped)) const WrappedHomeCard(),
      if (shows(HomeSection.shortcuts)) const HomeShortcuts(),
      if (!isNew) ...[
        DashboardHeading(
          tr('This month · {month}', {'month': monthLabel(data.month)}),
        ),
        SpendingTiles(today: data.todayExpense, week: data.weekExpense),
      ],
      if (shows(HomeSection.plans)) ...[
        DashboardHeading(tr('Plans and loans')),
        if (features.contains(AppFeature.loans)) const LoansHomeCard(),
        if (features.contains(AppFeature.challenges)) const ChallengeHomeCard(),
        if (features.contains(AppFeature.investments))
          const InvestmentsHomeCard(),
        if (features.contains(AppFeature.goals)) const FestivalHomeCard(),
      ],
      if (shows(HomeSection.topSpending)) ...[
        DashboardHeading(tr('Top spending')),
        TopCategoriesCard(
          categories: data.topCategories,
          monthExpense: totals.expense,
        ),
      ],
      if (shows(HomeSection.recent)) ...[
        DashboardHeading(
          tr('Recent'),
          trailing: TextButton(
            onPressed: () => context.go(AppRoutes.transactions),
            child: Text(tr('See all')),
          ),
        ),
        RecentTransactionsCard(items: data.recent),
      ],
      // Closed until opened: nice to have, not needed every day.
      if (shows(HomeSection.extras))
        HomeMoreSection(
          children: [
            if (features.contains(AppFeature.badges)) const StreakCard(),
            if (features.contains(AppFeature.feelings)) const RegretMeterCard(),
            if (features.contains(AppFeature.insights)) const InsightsCard(),
          ],
        ),
    ]);
    // On a tablet the figures stay on the left while the rest scrolls.
    return WideColumns(
      lead: cards.sublist(0, first.length),
      body: cards.sublist(first.length),
    );
  }
}

/// The first cards of Home arrive one after another. The ones further down
/// are plain, so scrolling back up never replays an animation.
List<Widget> _arriving(List<Widget> cards) => [
  for (final (index, card) in cards.indexed) arriving(index, card),
];
