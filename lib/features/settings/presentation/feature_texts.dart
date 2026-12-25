import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/settings/domain/app_features.dart';

/// The name of a mode. The lightest one is "Simple" and not "Light", which is
/// the name of the light theme.
String modeTitle(FeatureMode mode) => switch (mode) {
  FeatureMode.simple => tr('Simple mode'),
  FeatureMode.medium => tr('Standard mode'),
  FeatureMode.advanced => tr('Full mode'),
};

/// The line under the name of a mode.
String modeLine(FeatureMode mode) => switch (mode) {
  FeatureMode.simple => tr('Write down what you spend and earn. Nothing else.'),
  FeatureMode.medium => tr('Plan bills, loans and goals too.'),
  FeatureMode.advanced => tr('Everything the app can do.'),
};

/// What a mode has that the one below it does not.
String modeAdds(FeatureMode mode) => switch (mode) {
  FeatureMode.simple => tr(
    'Accounts, categories, a budget, reports and a backup.',
  ),
  FeatureMode.medium => tr(
    'Adds recurring bills, loans, savings goals, credit cards, zakat, the '
    'bazar list, SMS paste and more reports.',
  ),
  FeatureMode.advanced => tr(
    'Adds investments, gold and silver, trips, split a bill, insights, '
    'challenges, badges and checks.',
  ),
};

/// The heading of a group of switches.
String groupTitle(FeatureGroup group) => switch (group) {
  FeatureGroup.core => tr('Always there'),
  FeatureGroup.money => tr('Money'),
  FeatureGroup.plans => tr('Plans and shopping'),
  FeatureGroup.trips => tr('Trips and sharing'),
  FeatureGroup.faith => tr('Faith'),
  FeatureGroup.fun => tr('For fun'),
  FeatureGroup.entering => tr('Entering'),
  FeatureGroup.reports => tr('Reports'),
  FeatureGroup.home => tr('Home'),
  FeatureGroup.tools => tr('Tools'),
  FeatureGroup.alerts => tr('Alerts'),
};

/// The name of a feature, as its switch says it.
String featureTitle(AppFeature feature) => switch (feature) {
  AppFeature.addBasics => tr('Add income, expense and transfer'),
  AppFeature.accounts => tr('Accounts'),
  AppFeature.categories => tr('Categories'),
  AppFeature.transactions => tr('Transactions'),
  AppFeature.budget => tr('Budget'),
  AppFeature.reports => tr('Reports'),
  AppFeature.homeBasics => tr('Home'),
  AppFeature.backup => tr('Backup and export'),
  AppFeature.settings => tr('Settings'),
  AppFeature.phoneShortcuts => tr('Shortcuts and the widget'),
  AppFeature.searchFilters => tr('Search filters'),
  AppFeature.smsPaste => tr('Paste an SMS'),
  AppFeature.addSeveral => tr('Add several entries'),
  AppFeature.splitEntry => tr('Split over categories'),
  AppFeature.receipts => tr('Photo of the receipt'),
  AppFeature.csvImport => tr('Import from CSV'),
  AppFeature.recurring => tr('Recurring bills and salary'),
  AppFeature.goals => tr('Savings goals'),
  AppFeature.budgetExtras => tr('Budget extras'),
  AppFeature.bazar => tr('Bazar list'),
  AppFeature.loans => tr('Loans (dhar / baki)'),
  AppFeature.creditCards => tr('Credit cards'),
  AppFeature.zakat => tr('Zakat'),
  AppFeature.reportsExtras => tr('More reports'),
  AppFeature.moneyLasts => tr('How long your money lasts'),
  AppFeature.homeShortcuts => tr('Home shortcuts'),
  AppFeature.homeTopSpending => tr('Top spending on Home'),
  AppFeature.reminders => tr('Daily reminder and sounds'),
  AppFeature.dollars => tr('Dollar spending on a card'),
  AppFeature.investments => tr('Investments'),
  AppFeature.metals => tr('Gold and silver'),
  AppFeature.trips => tr('Trips and events'),
  AppFeature.splitBill => tr('Split a bill'),
  AppFeature.bazarForm => tr('Bazar list from a Google Form'),
  AppFeature.feelings => tr('How it felt'),
  AppFeature.insights => tr('Insights and habits'),
  AppFeature.wrapped => tr('Month wrapped'),
  AppFeature.challenges => tr('Challenges'),
  AppFeature.badges => tr('Badges and streaks'),
  AppFeature.balanceAudit => tr('Balance check'),
  AppFeature.dataCheck => tr('Entries to check'),
  AppFeature.bulkEdit => tr('Choose several entries'),
  AppFeature.categoryTidy => tr('Merge categories'),
  AppFeature.csvTools => tr('CSV tools'),
};

/// One line saying what a feature is, under its switch on the Modes page and
/// under an entry that is turned off on More. What is always there has no
/// switch, so no line.
String featureHelp(AppFeature feature) => switch (feature) {
  AppFeature.searchFilters => tr(
    'Narrow a search by account, category, amount or date.',
  ),
  AppFeature.smsPaste => tr(
    'Paste a bank or bKash message and the entry fills itself.',
  ),
  AppFeature.addSeveral => tr('Write many entries on one screen, save once.'),
  AppFeature.splitEntry => tr('One receipt, several categories.'),
  AppFeature.receipts => tr('Keep a photo of the receipt with an entry.'),
  AppFeature.csvImport => tr('Bring in entries from a spreadsheet (CSV).'),
  AppFeature.recurring => tr('Rent, bills and salary, entered once'),
  AppFeature.goals => tr('Save up for Eid, a laptop or a trip'),
  AppFeature.budgetExtras => tr(
    'Carry over what is left, the pace of spending, "Can I afford it?".',
  ),
  AppFeature.bazar => tr('A shopping list with prices'),
  AppFeature.loans => tr('Money you lent or borrowed'),
  AppFeature.creditCards => tr('Card limit, bill day and bill reminders.'),
  AppFeature.zakat => tr('How much zakat is due'),
  AppFeature.reportsExtras => tr(
    'The year view, total balance over time, spending by account, income by '
    'category, savings rate.',
  ),
  AppFeature.moneyLasts => tr('How many days your money lasts at this pace.'),
  AppFeature.homeShortcuts => tr('A row of quick buttons on Home.'),
  AppFeature.homeTopSpending => tr(
    'The three categories that took the most this month. Reports has them all.',
  ),
  AppFeature.reminders => tr(
    'A daily nudge to write the day down, and alert sounds.',
  ),
  AppFeature.dollars => tr(
    'Spend in dollars on a card; the rate turns it into taka.',
  ),
  AppFeature.investments => tr('Money put into a business'),
  AppFeature.metals => tr('Your gold and silver, valued today'),
  AppFeature.trips => tr('What a trip or an occasion cost'),
  AppFeature.splitBill => tr('Share a bill with friends'),
  AppFeature.bazarForm => tr('Read the bazar list from a Google Form.'),
  AppFeature.feelings => tr(
    'Mark an expense Needed, Wanted or Regret, and see the month on Home.',
  ),
  AppFeature.insights => tr('What your spending says'),
  AppFeature.wrapped => tr('Your month as a short story'),
  AppFeature.challenges => tr('Dare yourself to spend less'),
  AppFeature.badges => tr('Streaks and rewards'),
  AppFeature.balanceAudit => tr(
    'Count the cash and check the app agrees, with a weekly nudge.',
  ),
  AppFeature.dataCheck => tr('Duplicates, odd dates and amounts'),
  AppFeature.bulkEdit => tr(
    'Tick many entries in a list and change them together.',
  ),
  AppFeature.categoryTidy => tr(
    'Join two categories that mean the same into one.',
  ),
  AppFeature.csvTools => tr('Extra tools for the CSV import.'),
  _ => '',
};

/// What also happens when a feature that has data is hidden by hand: what
/// goes on quietly, or stops. Empty when nothing needs saying.
String hideNote(AppFeature feature) => switch (feature) {
  AppFeature.recurring => tr(
    'Rules that add themselves keep adding. Their reminders stop.',
  ),
  AppFeature.loans ||
  AppFeature.creditCards ||
  AppFeature.zakat ||
  AppFeature.reminders => tr('Its reminders stop.'),
  AppFeature.budgetExtras => tr('A carry over that is on keeps working.'),
  _ => '',
};

/// The names of [features] for a short message: the first three, then how many
/// more.
String featureNames(List<AppFeature> features) {
  final first = features.take(3).map(featureTitle).join(', ');
  if (features.length <= 3) return first;
  return '$first ${tr('and {n} more', {'n': features.length - 3})}';
}

/// The question on the card Home shows when the entries suggest [feature].
String offerTitle(AppFeature feature) => switch (feature) {
  AppFeature.loans => tr('Keeping track of dhar?'),
  AppFeature.recurring => tr('The same bill every month?'),
  AppFeature.zakat => tr('Thinking of zakat?'),
  AppFeature.investments => tr('Putting money into something?'),
  AppFeature.metals => tr('Buying gold or silver?'),
  _ => '',
};

/// The line under it: what was seen, and what the feature does.
String offerBody(AppFeature feature) => switch (feature) {
  AppFeature.loans => tr(
    'A few of your entries mention dhar or baki. Loans keeps who owes whom, '
    'with reminders.',
  ),
  AppFeature.recurring => tr(
    'Some amounts come again every month. Recurring writes them for you and '
    'reminds you before they are due.',
  ),
  AppFeature.zakat => tr(
    'You wrote about zakat. The Zakat screen works out what is due and '
    'reminds you once a year.',
  ),
  AppFeature.investments => tr(
    'Some entries look like savings or investments. Investments keeps what '
    'you put in and what it earns.',
  ),
  AppFeature.metals => tr(
    'Your entries mention gold or silver. Gold & silver values what you hold '
    'today.',
  ),
  _ => '',
};
