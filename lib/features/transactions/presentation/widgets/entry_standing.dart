import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/transactions/domain/category_standing.dart';
import 'package:hishab/features/transactions/domain/expense_split.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/category_standing_providers.dart';
import 'package:hishab/features/transactions/presentation/widgets/category_standing_note.dart';
import 'package:intl/intl.dart';

/// The [CategoryStandingNote] of one category of the entry being written, which
/// follows the typing. Nothing while the numbers are not read yet.
class EntryStanding extends ConsumerWidget {
  const EntryStanding({
    required this.categoryId,
    required this.parts,
    required this.type,
    required this.day,
    required this.categories,
    this.saved,
    super.key,
  });

  final int categoryId;

  /// The whole entry: one part, or all the parts of a split. Two parts can
  /// count in the same category or budget (Food, and Fish inside it).
  final List<SplitPart> parts;
  final TransactionType type;
  final DateTime day;

  /// Every category of [type].
  final List<Category> categories;

  /// The entry being edited as it is saved now, which the month's numbers
  /// already hold. Null for a new one, or when it was of another kind.
  final ({int categoryId, int amount, DateTime date})? saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = monthStart(day);
    final standing = ref
        .watch(
          categoryStandingProvider((
            categoryId: categoryId,
            type: type,
            month: month,
          )),
        )
        .value;
    final category = categories.where((c) => c.id == categoryId).firstOrNull;
    if (standing == null || category == null) return const SizedBox.shrink();

    final old = saved;
    ({int entry, int counted}) within(int id) {
      final ids = categoryAndDescendantIds(id, categories);
      return (
        entry: splitTotal(parts.where((p) => ids.contains(p.categoryId))),
        counted:
            old != null &&
                ids.contains(old.categoryId) &&
                monthStart(old.date) == month
            ? old.amount
            : 0,
      );
    }

    final own = within(categoryId);
    final budgetId = standing.budget?.categoryId;
    final budget = budgetId == null ? own : within(budgetId);
    return CategoryStandingNote(
      line: standingLine(
        standing,
        entry: own.entry,
        counted: own.counted,
        budgetEntry: budget.entry,
        budgetCounted: budget.counted,
      ),
      categoryName: category.name,
      type: type,
      when: month == monthStart(ref.read(clockProvider)())
          ? tr('this month')
          : tr('in {month}', {'month': DateFormat('MMM yyyy').format(month)}),
    );
  }
}
