import 'package:hishab/core/l10n/bn_account_detail.dart';
import 'package:hishab/core/l10n/bn_add_several.dart';
import 'package:hishab/core/l10n/bn_afford.dart';
import 'package:hishab/core/l10n/bn_alert_sounds.dart';
import 'package:hishab/core/l10n/bn_alerts.dart';
import 'package:hishab/core/l10n/bn_backup_status.dart';
import 'package:hishab/core/l10n/bn_badges.dart';
import 'package:hishab/core/l10n/bn_balance_audit.dart';
import 'package:hishab/core/l10n/bn_bazar.dart';
import 'package:hishab/core/l10n/bn_budget_insights.dart';
import 'package:hishab/core/l10n/bn_bulk_edit.dart';
import 'package:hishab/core/l10n/bn_card_charges.dart';
import 'package:hishab/core/l10n/bn_categories_pack.dart';
import 'package:hishab/core/l10n/bn_category_standing.dart';
import 'package:hishab/core/l10n/bn_category_tidy.dart';
import 'package:hishab/core/l10n/bn_challenges.dart';
import 'package:hishab/core/l10n/bn_colors.dart';
import 'package:hishab/core/l10n/bn_core.dart';
import 'package:hishab/core/l10n/bn_daily.dart';
import 'package:hishab/core/l10n/bn_data_check.dart';
import 'package:hishab/core/l10n/bn_data_privacy.dart';
import 'package:hishab/core/l10n/bn_debts.dart';
import 'package:hishab/core/l10n/bn_dollars.dart';
import 'package:hishab/core/l10n/bn_drive.dart';
import 'package:hishab/core/l10n/bn_drive_ask.dart';
import 'package:hishab/core/l10n/bn_entry_form.dart';
import 'package:hishab/core/l10n/bn_errors.dart';
import 'package:hishab/core/l10n/bn_feelings.dart';
import 'package:hishab/core/l10n/bn_festivals.dart';
import 'package:hishab/core/l10n/bn_filters.dart';
import 'package:hishab/core/l10n/bn_form.dart';
import 'package:hishab/core/l10n/bn_forms.dart';
import 'package:hishab/core/l10n/bn_friendly.dart';
import 'package:hishab/core/l10n/bn_fun.dart';
import 'package:hishab/core/l10n/bn_goals.dart';
import 'package:hishab/core/l10n/bn_guide.dart';
import 'package:hishab/core/l10n/bn_home_layout.dart';
import 'package:hishab/core/l10n/bn_import_tools.dart';
import 'package:hishab/core/l10n/bn_insights.dart';
import 'package:hishab/core/l10n/bn_insights_plus.dart';
import 'package:hishab/core/l10n/bn_investment_facts.dart';
import 'package:hishab/core/l10n/bn_investments.dart';
import 'package:hishab/core/l10n/bn_loan_insights.dart';
import 'package:hishab/core/l10n/bn_merge.dart';
import 'package:hishab/core/l10n/bn_metals.dart';
import 'package:hishab/core/l10n/bn_modes.dart';
import 'package:hishab/core/l10n/bn_money_lasts.dart';
import 'package:hishab/core/l10n/bn_more.dart';
import 'package:hishab/core/l10n/bn_notes.dart';
import 'package:hishab/core/l10n/bn_notifications.dart';
import 'package:hishab/core/l10n/bn_overdrawn.dart';
import 'package:hishab/core/l10n/bn_privacy_policy.dart';
import 'package:hishab/core/l10n/bn_quick.dart';
import 'package:hishab/core/l10n/bn_receipts.dart';
import 'package:hishab/core/l10n/bn_recurring.dart';
import 'package:hishab/core/l10n/bn_report_links.dart';
import 'package:hishab/core/l10n/bn_report_pdf.dart';
import 'package:hishab/core/l10n/bn_rollover.dart';
import 'package:hishab/core/l10n/bn_search.dart';
import 'package:hishab/core/l10n/bn_setup.dart';
import 'package:hishab/core/l10n/bn_sms.dart';
import 'package:hishab/core/l10n/bn_split.dart';
import 'package:hishab/core/l10n/bn_split_entry.dart';
import 'package:hishab/core/l10n/bn_tags.dart';
import 'package:hishab/core/l10n/bn_tree_totals.dart';
import 'package:hishab/core/l10n/bn_tx_overview.dart';
import 'package:hishab/core/l10n/bn_whats_new.dart';
import 'package:hishab/core/l10n/bn_wrapped.dart';
import 'package:hishab/core/l10n/bn_year_view.dart';
import 'package:hishab/core/l10n/bn_zakat.dart';

/// Bangla for the texts of the app, by their English text. See `tr`.
///
/// Each feature keeps its own map (`bn_<feature>.dart`) and it is merged here.
const bnStrings = <String, String>{
  ...bnAddSeveral,
  ...bnAfford,
  ...bnBadges,
  ...bnBazar,
  ...bnBulkEdit,
  ...bnCardCharges,
  ...bnMoneyLasts,
  ...bnCategoryStanding,
  ...bnCategoryTidy,
  ...bnCategoriesPack,
  ...bnChallenges,
  ...bnCore,
  ...bnDaily,
  ...bnDataCheck,
  ...bnDriveAsk,
  ...bnModes,
  ...bnWhatsNew,
  ...bnDataPrivacy,
  ...bnDebts,
  ...bnDollars,
  ...bnDrive,
  ...bnEntryForm,
  ...bnErrors,
  ...bnFeelings,
  ...bnReceipts,
  ...bnReportPdf,
  ...bnSplitEntry,
  ...bnFestivals,
  ...bnFilters,
  ...bnFriendly,
  ...bnForm,
  ...bnForms,
  ...bnNotes,
  ...bnColors,
  ...bnFun,
  ...bnGoals,
  ...bnInsights,
  ...bnInvestments,
  ...bnMerge,
  ...bnMetals,
  ...bnNotifications,
  ...bnOverdrawn,
  ...bnBalanceAudit,
  ...bnPrivacyPolicy,
  ...bnQuick,
  ...bnRecurring,
  ...bnRollover,
  ...bnTreeTotals,
  ...bnSms,
  ...bnSearch,
  ...bnSetup,
  ...bnAlertSounds,
  ...bnMore,
  ...bnInvestmentFacts,
  ...bnInsightsPlus,
  ...bnLoanInsights,
  ...bnReportLinks,
  ...bnBudgetInsights,
  ...bnAccountDetail,
  ...bnTxOverview,
  ...bnBackupStatus,
  ...bnSplit,
  ...bnTags,
  ...bnWrapped,
  ...bnYearView,
  ...bnAlerts,
  ...bnGuide,
  ...bnHomeLayout,
  ...bnImportTools,
  ...bnZakat,
};
