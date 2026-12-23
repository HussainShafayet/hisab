import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/scroll_aware_fab.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/recurring/presentation/providers/recurring_providers.dart';
import 'package:hishab/features/recurring/presentation/widgets/due_recurring_card.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/hidden_income.dart';

/// "Every month" and so on.
String frequencyText(RecurrenceFrequency frequency) => switch (frequency) {
  RecurrenceFrequency.weekly => tr('Every week'),
  RecurrenceFrequency.monthly => tr('Every month'),
  RecurrenceFrequency.yearly => tr('Every year'),
};

enum _RuleAction { pause, resume, delete }

/// The things that repeat, like rent and a salary: what is due, and all of
/// them.
class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    RecurringRule rule,
    _RuleAction action,
  ) async {
    final repository = ref.read(recurringRepositoryProvider);
    switch (action) {
      case _RuleAction.pause:
        await repository.setPaused(rule.id, paused: true);
      case _RuleAction.resume:
        await repository.setPaused(
          rule.id,
          paused: false,
          today: ref.read(clockProvider)(),
        );
      case _RuleAction.delete:
        // No question: the message has an Undo that brings it back as it was.
        final messenger = ScaffoldMessenger.of(context);
        try {
          final deleted = await repository.deleteRule(rule.id);
          messenger.showMessage(
            tr('"{name}" deleted', {'name': rule.title}),
            duration: undoDuration,
            action: SnackBarAction(
              label: tr('Undo'),
              onPressed: () => repository.restoreRule(deleted),
            ),
          );
        } on Object catch (error) {
          messenger.showError(describeError(error));
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recurringRulesProvider);
    final theme = Theme.of(context);
    final colors = context.financeColors;

    return ScrollAwareFabScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Recurring')),
          actions: const [HelpButton('recurring')],
        ),
        floatingActionButton: ScrollAwareFab(
          child: FloatingActionButton.extended(
            onPressed: () => context.push(AppRoutes.newRecurring),
            icon: const Icon(Icons.add),
            label: Text(tr('Add recurring')),
          ),
        ),
        body: rules.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: describeError(error),
            onRetry: () => ref.invalidate(recurringRulesProvider),
          ),
          data: (list) {
            if (list.isEmpty) {
              return EmptyState(
                icon: Icons.repeat,
                title: tr('Nothing repeats yet'),
                message: tr(
                  'Add rent, bills or a salary once, and Taka Gelo Koi reminds you or '
                  'adds them for you.',
                ),
                action: FilledButton(
                  onPressed: () => context.push(AppRoutes.newRecurring),
                  child: Text(tr('Add recurring')),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const DueRecurringCard(),
                for (final rule in list)
                  ListTile(
                    key: ValueKey('rule-${rule.id}'),
                    onTap: () => context.push(AppRoutes.editRecurring(rule.id)),
                    leading: CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.repeat,
                        color: rule.type == TransactionType.income
                            ? colors.income
                            : colors.expense,
                      ),
                    ),
                    title: Text(
                      rule.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      _subtitle(rule, ref.watch(todayProvider)),
                      maxLines: 3,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.3,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child:
                                rule.type == TransactionType.income &&
                                    ref.watch(incomeHiddenProvider)
                                ? HiddenIncome(
                                    style: theme.textTheme.titleSmall?.tabular
                                        .copyWith(color: colors.income),
                                  )
                                : Text(
                                    formatPoisha(rule.amount),
                                    style: theme.textTheme.titleSmall?.tabular
                                        .copyWith(
                                          color:
                                              rule.type ==
                                                  TransactionType.income
                                              ? colors.income
                                              : colors.expense,
                                        ),
                                  ),
                          ),
                        ),
                        PopupMenuButton<_RuleAction>(
                          key: ValueKey('menu-${rule.id}'),
                          onSelected: (action) =>
                              _onAction(context, ref, rule, action),
                          itemBuilder: (context) => [
                            if (rule.isPaused)
                              PopupMenuItem(
                                value: _RuleAction.resume,
                                child: Text(tr('Resume')),
                              )
                            else
                              PopupMenuItem(
                                value: _RuleAction.pause,
                                child: Text(tr('Pause')),
                              ),
                            PopupMenuItem(
                              value: _RuleAction.delete,
                              child: Text(tr('Delete')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// "Every month · Next 5 Nov · Adds itself", or why it is not coming. Days
  /// not added or skipped yet are said to be waiting, and "Next" is always a
  /// day still to come.
  String _subtitle(RecurringRule rule, DateTime today) {
    String day(DateTime date) => dueDayText(date, today);
    final waiting = rule.isPaused ? <DateTime>[] : dueDates(rule, today);
    final next = nextDayAfter(rule, today);
    final parts = [
      frequencyText(rule.frequency),
      if (rule.isPaused)
        tr('Paused')
      else if (rule.isFinished)
        tr('Ended')
      else ...[
        if (waiting.length == 1)
          tr('Waiting since {date}', {'date': day(waiting.first)})
        else if (waiting.length > 1)
          tr('{n} waiting since {date}', {
            'n': waiting.length,
            'date': day(waiting.first),
          }),
        if (next != null) tr('Next {date}', {'date': day(next)}),
      ],
      if (rule.autoAdd) tr('Adds itself'),
    ];
    return parts.join(' · ');
  }
}
