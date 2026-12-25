import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/press_sink.dart';
import 'package:hishab/core/widgets/save_tick.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/dashboard/domain/quick_entries.dart';
import 'package:hishab/features/dashboard/presentation/providers/quick_entries_provider.dart';
import 'package:hishab/features/dashboard/presentation/widgets/dashboard_cards.dart';
import 'package:hishab/features/transactions/domain/note_label.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';

/// A second tap on the same button within this time is a slip, not a second
/// expense.
const _slip = Duration(seconds: 2);

/// The expenses written again and again, each one tap from being written
/// today. The message has an Undo.
class QuickEntryRow extends ConsumerStatefulWidget {
  const QuickEntryRow({super.key});

  @override
  ConsumerState<QuickEntryRow> createState() => _QuickEntryRowState();
}

class _QuickEntryRowState extends ConsumerState<QuickEntryRow> {
  final _tapped = <String, DateTime>{};

  Future<void> _write(QuickEntry entry) async {
    final key = '${entry.categoryId}|${entry.accountId}|${entry.amount}';
    final now = DateTime.now();
    final last = _tapped[key];
    if (last != null && now.difference(last) < _slip) return;
    _tapped[key] = now;

    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(transactionsRepositoryProvider);
    try {
      final id = await repository.addTransaction(
        TransactionInput(
          type: TransactionType.expense,
          amount: entry.amount,
          accountId: entry.accountId,
          categoryId: entry.categoryId,
          date: ref.read(clockProvider)(),
          note: entry.note,
        ),
      );
      if (mounted) showSaveTick(context);
      messenger.showMessage(
        tr('{name} {amount} written.', {
          'name': _label(entry),
          'amount': formatPoisha(entry.amount),
        }),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () async {
            try {
              await repository.deleteTransaction(id);
              _tapped.remove(key);
            } on Object catch (e) {
              messenger.showError(describeError(e));
            }
          },
        ),
      );
    } on Object catch (e) {
      _tapped.remove(key);
      messenger.showError(describeError(e));
    }
  }

  /// The button's ground: a glow of the category's color from the top, faint
  /// enough for the words on it.
  BoxDecoration? _ground(int? color) => color == null
      ? null
      : BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(color).withValues(alpha: 0.24),
              Color(color).withValues(alpha: 0.04),
            ],
          ),
        );

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(quickEntriesProvider).value ?? const [];
    if (entries.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final categories = {
      for (final c in ref.watch(categoriesProvider(true)).value ?? const [])
        c.id: c,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardHeading(tr('One tap, written')),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, entry) in entries.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: PressSink(
                      child: Material(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: Corners.card,
                        clipBehavior: Clip.antiAlias,
                        child: Tooltip(
                          // Also what a screen reader says the tap does.
                          message: tr('Writes this expense today'),
                          child: Ink(
                            decoration: _ground(
                              categories[entry.categoryId]?.color,
                            ),
                            child: InkWell(
                              key: ValueKey('quick-entry-$index'),
                              onTap: () => _write(entry),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 12,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (categories[entry.categoryId]
                                        case final category?) ...[
                                      ExcludeSemantics(
                                        child: CategoryAvatar(
                                          icon: category.icon,
                                          color: category.color,
                                          radius: 17,
                                          square: true,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    Text(
                                      _label(entry),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        formatPoisha(entry.amount),
                                        style: theme
                                            .textTheme
                                            .titleMedium
                                            ?.tabular
                                            .copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The note it is called by, or its category.
String _label(QuickEntry entry) =>
    entry.note.isEmpty ? categoryLabel(entry.label) : noteLabel(entry.label);
