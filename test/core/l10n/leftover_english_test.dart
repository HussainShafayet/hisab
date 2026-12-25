// Opens the pages of the app in Bangla and looks for English that stayed: a
// text written without `tr`, or a word inside a longer text. Everything a
// person types is in Bangla here, so what is found is the app's own.
//
// `bn_strings_test.dart` checks that every `tr` text has its Bangla; this one
// finds the texts that never went through `tr`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/router/app_router.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/bazar/data/bazar_repository.dart';
import 'package:hishab/features/budget/data/budgets_repository.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/challenges/data/challenges_repository.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/debts/data/debts_repository.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/help/domain/guide_content.dart';
import 'package:hishab/features/investments/data/investments_repository.dart';
import 'package:hishab/features/recurring/data/recurring_repository.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';
import 'package:hishab/features/tags/data/tags_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

/// What is written with Latin letters in Bangla too: names of things, file
/// kinds and the words to type.
final _allowed = <Pattern>[
  'Taka Gelo Koi',
  // Files and the places they go to.
  RegExp(
    r'\b(CSV|csv|MB|PDF|JSON|UTF|Google|Sheets?|Excel|Drive|Downloads|Hishab)\b',
  ),
  RegExp(r'[\w.-]+@[\w.]+'),
  RegExp(r'[\w-]+(\.[\w-]+)*\.(json|csv|com)\b'),
  // Google's own words, on the way to a published sheet.
  'File, Download, Comma-separated values',
  RegExp(
    r'\b(File|Share|Publish( to web)?|Comma-separated values|Responses|'
    r'Link to|Item|Quantity|Collect email addresses|Limit to|response|'
    r'Send|link)\b',
  ),
  // Lines to type, and the id in a bank's message.
  RegExp(
    r'\b(rickshaw|bazar|bkash|salary|yesterday|gotokal|days ago|bou|oshudh|'
    r'ammu|doctor|baccha|hospital|pocket money|medicine|TrxID)\b',
  ),
  // Two spellings of one name, as the check for them would find.
  RegExp(r'\bUtilit(y|ies)\b'),
  // The other language is named in its own words.
  RegExp(r'^English$'),
  // The credit the rate service asks for, word for word.
  'Rates By Exchange Rate API',
];

final _latin = RegExp('[A-Za-z]{2,}');

String? _leftover(String text) {
  var rest = text;
  for (final pattern in _allowed) {
    rest = rest.replaceAll(pattern, ' ');
  }
  return _latin.hasMatch(rest) ? text : null;
}

/// Every text on the screen, and what a screen reader says for it.
Iterable<String> _texts(WidgetTester tester) sync* {
  for (final widget in tester.allWidgets) {
    switch (widget) {
      case RichText(:final text):
        yield text.toPlainText();
      case Semantics(:final properties):
        yield* [
          properties.label,
          properties.hint,
          properties.value,
          properties.tooltip,
        ].nonNulls;
      case Tooltip(:final message):
        if (message != null) yield message;
      default:
    }
  }
}

/// One of everything, all with Bangla names.
Future<Map<String, int>> _seed(AppDatabase db) async {
  final accounts = AccountsRepository(db);
  final cash = await accounts.createAccount(
    name: 'নগদ',
    type: AccountType.cash,
    openingBalance: 500000,
  );
  final card = await accounts.createAccount(
    name: 'কার্ড',
    type: AccountType.creditCard,
    openingBalance: -200000,
    creditLimit: 5000000,
    usdLimit: 100000,
  );
  await db.categoriesDao.insertDefaults();
  final categories = await db.categoriesDao.getAll();
  final spent = categories.firstWhere((c) => c.type == CategoryType.expense);
  final earned = categories.firstWhere((c) => c.type == CategoryType.income);
  late int entry;
  for (final (type, amount, category, day) in [
    (TransactionType.income, 4500000, earned.id, 1),
    (TransactionType.expense, 125000, spent.id, 3),
    (TransactionType.expense, 35000, spent.id, 11),
  ]) {
    entry = await addTransaction(
      db,
      type: type,
      amount: amount,
      accountId: cash,
      categoryId: category,
      date: DateTime(2026, 10, day, 12),
      note: 'নমুনা',
    );
  }
  final budgets = BudgetsRepository(db);
  final month = DateTime(2026, 10);
  await budgets.setBudget(month: month, amount: 2000000);
  await budgets.setBudget(month: month, amount: 100000, categoryId: spent.id);
  final debts = DebtsRepository(db);
  final debt = await debts.createDebt(
    person: 'রহিম',
    direction: DebtDirection.lent,
    amount: 300000,
    openedOn: DateTime(2026, 10, 3, 10),
    dueOn: DateTime(2026, 10, 9),
  );
  await debts.createDebt(
    person: 'করিম',
    direction: DebtDirection.borrowed,
    amount: 100000,
    openedOn: DateTime(2026, 10, 3, 10),
    accountId: cash,
  );
  final goal = await GoalsRepository(
    db,
  ).createGoal(name: 'ল্যাপটপ', target: 8000000, targetDate: DateTime(2027, 3));
  await GoalsRepository(db)
      .addEntry(goal, amount: 500000, date: DateTime(2026, 10, 5));
  final investment = await InvestmentsRepository(db)
      .createInvestment(name: 'জমি', startedOn: DateTime(2026, 9));
  final challenge = await ChallengesRepository(db).create(
    title: 'কম খরচ',
    kind: ChallengeKind.limit,
    startDate: DateTime(2026, 10, 8),
    endDate: DateTime(2026, 10, 20),
    limit: 200000,
    categoryId: spent.id,
  );
  final rule = await RecurringRepository(db).createRule(
    title: 'ভাড়া',
    type: TransactionType.expense,
    amount: 1500000,
    accountId: cash,
    categoryId: spent.id,
    frequency: RecurrenceFrequency.monthly,
    startDate: DateTime(2026, 10, 15),
  );
  await BazarRepository(db).addItem('আলু', quantity: 2, price: 4000);
  final tag = await TagsRepository(db).createTag('কক্সবাজার');
  return {
    'cash': cash,
    'card': card,
    'category': spent.id,
    'entry': entry,
    'debt': debt,
    'goal': goal,
    'investment': investment,
    'challenge': challenge,
    'rule': rule,
    'tag': tag,
  };
}

/// Opens [routes] one after another and lists what is in English on each.
Future<void> _check(
  WidgetTester tester,
  AppDatabase db,
  List<String> Function(Map<String, int> ids) routes,
) async {
  // Tall enough for a whole page, so its lists build to the end.
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(412, 6000);
  addTearDown(tester.view.reset);
  const bangla = AppPreferences(language: AppLanguage.bangla);
  await tester.runAsync(() => initializeDateFormatting('bn'));
  await SettingsRepository(db).save(bangla);
  final ids = await _seed(db);
  await pumpAppWithDatabase(
    tester,
    db,
    overrides: [initialPreferencesProvider.overrideWithValue(bangla)],
  );
  final GoRouter router = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  ).read(routerProvider);

  final found = <String>{};
  for (final route in routes(ids)) {
    router.go(route);
    await tester.pumpAndSettle();
    for (final text in _texts(tester)) {
      if (_leftover(text) case final left?) {
        found.add('$route: ${left.replaceAll('\n', ' / ')}');
      }
    }
  }
  expect(found, isEmpty, reason: found.join('\n'));
}

void main() {
  testWithDatabase('the main pages and lists', (tester, db) async {
    await _check(
      tester,
      db,
      (_) => const [
        AppRoutes.home,
        AppRoutes.transactions,
        AppRoutes.budget,
        AppRoutes.reports,
        AppRoutes.more,
        AppRoutes.accounts,
        AppRoutes.categories,
        AppRoutes.debts,
        AppRoutes.tags,
        AppRoutes.notifications,
        AppRoutes.challenges,
        AppRoutes.investments,
        AppRoutes.goals,
        AppRoutes.recurring,
        AppRoutes.bazar,
        AppRoutes.bazarPrices,
        AppRoutes.zakat,
        AppRoutes.metals,
        AppRoutes.badges,
        AppRoutes.insights,
        AppRoutes.dataCheck,
        AppRoutes.search,
        AppRoutes.entries,
      ],
    );
  });

  testWithDatabase('the forms and the pages of one thing', (tester, db) async {
    await _check(
      tester,
      db,
      (ids) => [
        AppRoutes.addTransaction,
        AppRoutes.moveMoney,
        AppRoutes.addSeveral,
        AppRoutes.editTransaction(ids['entry']!),
        AppRoutes.newAccount,
        AppRoutes.editAccount(ids['card']!),
        AppRoutes.accountDetails(ids['cash']!),
        AppRoutes.accountDetails(ids['card']!),
        AppRoutes.auditAccount(ids['cash']!),
        AppRoutes.openingBalances,
        AppRoutes.newCategory(),
        AppRoutes.editCategory(ids['category']!),
        AppRoutes.newDebt,
        AppRoutes.splitBill,
        AppRoutes.debt(ids['debt']!),
        AppRoutes.editDebt(ids['debt']!),
        AppRoutes.debtPerson('রহিম'),
        AppRoutes.newGoal,
        AppRoutes.goalCategories,
        AppRoutes.goal(ids['goal']!),
        AppRoutes.newInvestment,
        AppRoutes.investment(ids['investment']!),
        AppRoutes.newChallenge,
        AppRoutes.editChallenge(ids['challenge']!),
        AppRoutes.newRecurring,
        AppRoutes.editRecurring(ids['rule']!),
        AppRoutes.tag(ids['tag']!),
        AppRoutes.wrapped(),
      ],
    );
  });

  testWithDatabase('settings, backup and the guide', (tester, db) async {
    await _check(
      tester,
      db,
      (_) => [
        AppRoutes.settings,
        for (final page in SettingsPage.values)
          AppRoutes.settingsPage(page.name),
        AppRoutes.alertSounds,
        AppRoutes.backup,
        AppRoutes.importCsv,
        AppRoutes.whatsNew,
        AppRoutes.help,
        for (final topic in guideTopics) AppRoutes.helpTopic(topic.id),
      ],
    );
  });
}
