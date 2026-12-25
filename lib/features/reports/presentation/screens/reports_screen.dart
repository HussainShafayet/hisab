import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/files/file_gateway.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/date_labels.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/date_range_picker.dart';
import 'package:hishab/core/widgets/month_switcher.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/range_banner.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/core/widgets/wide_columns.dart';
import 'package:hishab/core/widgets/year_switcher.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/reports/domain/period_totals.dart';
import 'package:hishab/features/reports/domain/report_data.dart';
import 'package:hishab/features/reports/presentation/providers/reports_providers.dart';
import 'package:hishab/features/reports/presentation/report_pdf.dart';
import 'package:hishab/features/reports/presentation/widgets/account_breakdown_card.dart';
import 'package:hishab/features/reports/presentation/widgets/balance_history_card.dart';
import 'package:hishab/features/reports/presentation/widgets/category_pie_card.dart';
import 'package:hishab/features/reports/presentation/widgets/category_tree_card.dart';
import 'package:hishab/features/reports/presentation/widgets/highlights_card.dart';
import 'package:hishab/features/reports/presentation/widgets/income_expense_bar_card.dart';
import 'package:hishab/features/reports/presentation/widgets/report_summary_card.dart';
import 'package:hishab/features/reports/presentation/widgets/top_expenses_card.dart';
import 'package:hishab/features/reports/presentation/widgets/year_cards.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';

/// Where the money went: totals, spending by category, income against expense
/// over the last months, and the biggest expenses. For a month, or any range
/// of days.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late DateTime _month = monthStart(ref.read(clockProvider)());

  /// The year view: a whole calendar year instead of a month.
  bool _yearMode = false;
  late int _year = ref.read(clockProvider)().year;

  /// The day the screen last saw, to move on with the calendar.
  late DateTime _today = ref.read(todayProvider);

  /// A custom range, which replaces the month while it is set.
  DateRange? _custom;

  Future<void> _pickRange() async {
    final picked = await pickDateRange(
      context,
      today: dateOnly(ref.read(clockProvider)()),
      initial: _custom,
    );
    if (picked != null && mounted) setState(() => _custom = picked);
  }

  /// While the PDF is being made; a second tap waits for it.
  bool _making = false;

  /// Makes the report that is on the screen into a PDF and opens the share
  /// sheet. Income that is hidden on the screen stays out of the file.
  Future<void> _sharePdf(DateRange range, String period) async {
    if (_making) return;
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await ref.read(reportProvider(range).future);
      final bytes = await buildReportPdf(
        data,
        period: period,
        madeAt: ref.read(clockProvider)(),
        withIncome: !ref.read(incomeHiddenProvider),
      );
      final start = range.start;
      String two(int n) => '$n'.padLeft(2, '0');
      await ref
          .read(fileGatewayProvider)
          .share(
            fileName:
                'taka-gelo-koi-${start.year}-${two(start.month)}-'
                '${two(start.day)}.pdf',
            bytes: bytes,
            mimeType: 'application/pdf',
          );
    } on Object {
      messenger.showError(tr('The PDF could not be made. Try again.'));
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    if (today != _today) {
      // On the current month or year: on to the new one. A chosen one stays.
      if (_month == monthStart(_today)) _month = monthStart(today);
      if (_year == _today.year) _year = today.year;
      _today = today;
    }
    final now = ref.watchNow();
    // The year view, by account and the income side are Standard reports.
    final extras = ref.watch(featureOnProvider(AppFeature.reportsExtras));
    final yearMode = _yearMode && extras;
    final range = _custom ?? (yearMode ? yearRange(_year) : monthRange(_month));
    final report = ref.watch(reportProvider(range));
    final yearMonths = yearMode && _custom == null
        ? ref.watch(yearMonthsProvider(_year)).value
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Reports')),
        actions: [
          const HelpButton('reports'),
          if (extras)
            IconButton(
              key: const ValueKey('report-pdf'),
              tooltip: tr('Share as PDF'),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: _making || !report.hasValue
                  ? null
                  : () => _sharePdf(
                      range,
                      _custom != null
                          ? rangeLabel(range)
                          : yearMode
                          ? localizeDigits('$_year')
                          : monthLabel(_month),
                    ),
            ),
          IconButton(
            tooltip: tr('Custom date range'),
            icon: const Icon(Icons.date_range),
            onPressed: _pickRange,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_custom case final custom?)
            RangeBanner(
              range: custom,
              onClear: () => setState(() => _custom = null),
            )
          else ...[
            if (extras)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SegmentedButton<bool>(
                  key: const ValueKey('report-mode'),
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: Theme.of(context)
                        .colorScheme
                        .primary,
                    selectedForegroundColor: Theme.of(context)
                        .colorScheme
                        .onPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                  ),
                  segments: [
                    ButtonSegment(value: false, label: Text(tr('Month'))),
                    ButtonSegment(value: true, label: Text(tr('Year'))),
                  ],
                  selected: {yearMode},
                  onSelectionChanged: (chosen) =>
                      setState(() => _yearMode = chosen.first),
                ),
              ),
            if (yearMode)
              YearSwitcher(
                year: _year,
                canGoNext: _year < now.year,
                onPrevious: () => setState(() => _year--),
                onNext: () => setState(() => _year++),
              )
            else
              MonthSwitcher(
                month: _month,
                canGoNext: _month.isBefore(monthStart(now)),
                onPrevious: () =>
                    setState(() => _month = addMonths(_month, -1)),
                onNext: () => setState(() => _month = addMonths(_month, 1)),
              ),
          ],
          Expanded(
            child: report.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                message: describeError(error),
                onRetry: () => ref.invalidate(reportProvider(range)),
              ),
              data: (data) => _ReportContent(
                data: data,
                isCustom: _custom != null,
                now: now,
                extras: extras,
                yearMonths: yearMonths,
                onOpenMonth: (month) => setState(() {
                  _yearMode = false;
                  _month = monthStart(month);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportContent extends StatefulWidget {
  const _ReportContent({
    required this.data,
    required this.isCustom,
    required this.now,
    required this.extras,
    this.yearMonths,
    this.onOpenMonth,
  });

  final ReportData data;
  final bool isCustom;
  final DateTime now;

  /// Whether the Standard reports (by account and so on) are on.
  final bool extras;

  /// The twelve months of the year when the report is for a year, else null.
  final List<MonthTotals>? yearMonths;

  /// Opens a month of the year view.
  final ValueChanged<DateTime>? onOpenMonth;

  @override
  State<_ReportContent> createState() => _ReportContentState();
}

class _ReportContentState extends State<_ReportContent> {
  /// The category tree, which "See all" scrolls to.
  final _tree = GlobalKey();

  void _showTree() {
    final target = _tree.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Motion.normal,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isCustom = widget.isCustom;
    final now = widget.now;
    final months = widget.yearMonths;
    final isYear = months != null;
    // This year is only as long as it has been.
    final tomorrow = dateOnly(now).add(const Duration(days: 1));
    final end = data.range.end.isAfter(tomorrow) ? tomorrow : data.range.end;
    final lead = <Widget>[
      if (data.totals.income == 0 &&
          data.totals.expense == 0 &&
          data.accounts.isEmpty)
        Card(
          key: const ValueKey('report-nothing'),
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Nothing recorded in this period.'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Add an entry and its numbers show up here.'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  key: const ValueKey('report-add-entry'),
                  onPressed: () => context.push(AppRoutes.addTransaction),
                  child: Text(tr('Add transaction')),
                ),
              ],
            ),
          ),
        ),
      ReportSummaryCard(
        totals: data.totals,
        previousTotals: data.previousTotals,
        previousLabel: isCustom
            ? rangeLabel(data.previousRange)
            : isYear
            ? localizeDigits('${data.previousRange.start.year}')
            : monthLabel(data.previousRange.start),
        days: daysBetween(data.range.start, end),
        range: data.range,
      ),
    ];
    final cards = [
      for (final (index, card) in [
        ...lead,
        if (months != null) ...[
          IncomeExpenseBarCard(months: months),
          MonthByMonthCard(
            months: months,
            now: now,
            onOpen: (month) => widget.onOpenMonth?.call(month),
          ),
        ],
        CategoryPieCard(
          categories: data.categories,
          incomeCategories: data.incomeCategories,
          range: data.range,
          onSeeAll: _showTree,
        ),
        CategoryTreeCard(
          key: _tree,
          showSwitch: false,
          expense: data.expenseBranches,
          income: data.incomeBranches,
          range: data.range,
        ),
        HighlightsCard(range: data.range),
        if (widget.extras)
          AccountBreakdownCard(accounts: data.accounts, range: data.range),
        if (!isYear) IncomeExpenseBarCard(months: data.months),
        if (widget.extras) const BalanceHistoryCard(),
        TopExpensesCard(items: data.topExpenses),
      ].indexed)
        arriving(index, card),
    ];
    // On a tablet the figures stay on the left while the cards scroll.
    return WideColumns(
      lead: cards.sublist(0, lead.length),
      body: cards.sublist(lead.length),
    );
  }
}
