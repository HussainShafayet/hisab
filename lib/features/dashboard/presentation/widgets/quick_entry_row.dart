import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/widgets/save_tick.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/press_sink.dart';
import 'package:hishab/features/dashboard/domain/quick_entries.dart';
import 'package:hishab/features/dashboard/presentation/providers/quick_entries_provider.dart';
import 'package:hishab/features/dashboard/presentation/widgets/dashboard_cards.dart';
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
          'name': entry.label,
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

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(quickEntriesProvider).value ?? const [];
    if (entries.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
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
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: Tooltip(
                          // Also what a screen reader says the tap does.
                          message: tr('Writes this expense today'),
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
                                  Text(
                                    entry.label,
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
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
