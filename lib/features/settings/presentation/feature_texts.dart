import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/settings/domain/app_features.dart';

/// The name of a mode. It reads "Light mode" and not "Light", which is already
/// the name of the light theme (and has its own Bangla word).
String modeTitle(FeatureMode mode) => switch (mode) {
  FeatureMode.simple => tr('Light mode'),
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
  AppFeature.dataCheck => tr('Data check'),
  AppFeature.bulkEdit => tr('Choose several entries'),
  AppFeature.categoryTidy => tr('Merge categories'),
  AppFeature.csvTools => tr('CSV tools'),
};
