import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/percent.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/features/reports/domain/category_total.dart';
import 'package:hishab/features/reports/domain/pie_slices.dart';
import 'package:hishab/features/reports/presentation/providers/reports_providers.dart';
import 'package:hishab/features/reports/presentation/report_links.dart';
import 'package:hishab/features/reports/presentation/widgets/report_card_title.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Spending (or income) by category: the biggest first, each with a bar of its
/// share.
class CategoryPieCard extends ConsumerStatefulWidget {
  const CategoryPieCard({
    required this.categories,
    this.incomeCategories = const [],
    this.range,
    this.onSeeAll,
    super.key,
  });

  /// Shows the whole category tree.
  final VoidCallback? onSeeAll;

  /// The period, so a tap on a category can list its entries.
  final DateRange? range;

  /// Spending by category, biggest first.
  final List<CategoryTotal> categories;

  /// Income by category, biggest first.
  final List<CategoryTotal> incomeCategories;

  @override
  ConsumerState<CategoryPieCard> createState() => _CategoryPieCardState();
}

class _CategoryPieCardState extends ConsumerState<CategoryPieCard> {
  void _show({required bool income}) =>
      ref.read(reportShowsIncomeProvider.notifier).show(income: income);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incomeHidden = ref.watch(incomeHiddenProvider);
    // Income by category is a Standard report; in Simple only the expenses.
    final extras = ref.watch(featureOnProvider(AppFeature.reportsExtras));
    final showIncome =
        ref.watch(reportShowsIncomeProvider) && !incomeHidden && extras;
    final slices = buildPieSlices(
      showIncome ? widget.incomeCategories : widget.categories,
    );
    final total = slices.fold(0, (sum, s) => sum + s.amount);
    final shares = percentShares([for (final s in slices) s.amount]);

    return Card(
      key: const ValueKey('category-pie'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ReportCardTitle(
                    showIncome
                        ? tr('Income by category')
                        : tr('Spending by category'),
                  ),
                ),
                if (widget.onSeeAll != null && slices.isNotEmpty)
                  TextButton(
                    key: const ValueKey('see-all-categories'),
                    onPressed: widget.onSeeAll,
                    child: Text(tr('See all')),
                  ),
              ],
            ),
            if (extras) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    key: const ValueKey('pie-expense'),
                    showCheckmark: false,
                    label: Text(tr('Expense')),
                    selected: !showIncome,
                    onSelected: (_) => _show(income: false),
                  ),
                  if (!incomeHidden)
                    ChoiceChip(
                      key: const ValueKey('pie-income'),
                      showCheckmark: false,
                      label: Text(tr('Income')),
                      selected: showIncome,
                      onSelected: (_) => _show(income: true),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (slices.isEmpty)
              Text(
                showIncome
                    ? tr('No income in this period.')
                    : tr('No expenses in this period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              Row(
                children: [
                  Text(
                    showIncome ? tr('Earned') : tr('Spent'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatPoisha(total),
                        key: const ValueKey('pie-total'),
                        style: theme.textTheme.titleMedium?.tabular.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final (index, slice) in slices.indexed)
                _LegendRow(
                  slice: slice,
                  total: total,
                  share: shares[index],
                  onTap: widget.range == null || slice.categoryId == null
                      ? null
                      : () => ReportLinks.category(
                          context,
                          ref,
                          categoryId: slice.categoryId!,
                          name: slice.label,
                          range: widget.range!,
                          type: showIncome
                              ? TransactionType.income
                              : TransactionType.expense,
                        ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.slice,
    required this.total,
    required this.share,
    this.onTap,
  });

  final PieSlice slice;
  final int total;

  /// Its percent; those of all the rows add up to 100.
  final String share;

  /// Lists the entries of the category.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: ValueKey('legend-${slice.categoryId ?? 'others'}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: _withBar(
          theme,
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Color(slice.color),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  slice.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                child: Text(
                  share,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall?.tabular.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // A long amount in big letters shrinks, so the row still fits.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.36,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatPoisha(slice.amount),
                    style: theme.textTheme.bodyMedium?.tabular,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The row with the bar of its share under it.
  Widget _withBar(ThemeData theme, Widget row) => Column(
    children: [
      row,
      const SizedBox(height: 4),
      GrowingBar(
        radius: 3,
        value: total <= 0 ? 0 : slice.amount / total,
        minHeight: 6,
        color: Color(slice.color),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
    ],
  );
}
