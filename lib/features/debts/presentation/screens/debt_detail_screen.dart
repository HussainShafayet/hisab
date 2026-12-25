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
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/progress_ring.dart';
import 'package:hishab/core/widgets/status_pages.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/domain/debt_charge.dart';
import 'package:hishab/features/debts/presentation/providers/debts_providers.dart';
import 'package:hishab/features/debts/presentation/widgets/debt_actions.dart';
import 'package:hishab/features/debts/presentation/widgets/debt_tile.dart';
import 'package:hishab/features/debts/presentation/widgets/loan_charge_dialog.dart';
import 'package:hishab/features/debts/presentation/widgets/loan_share.dart';
import 'package:hishab/features/debts/presentation/widgets/payoff_card.dart';
import 'package:hishab/features/debts/presentation/widgets/person_avatar.dart';
import 'package:hishab/features/transactions/domain/note_label.dart';
import 'package:intl/intl.dart';

/// One loan: what is left, the payments so far, and a way to add one.
class DebtDetailScreen extends ConsumerWidget {
  const DebtDetailScreen({required this.debtId, super.key});

  final int debtId;

  /// Takes a payment back at once; the message has an Undo that puts it
  /// back.
  Future<void> _deletePayment(
    BuildContext context,
    WidgetRef ref,
    DebtPayment payment,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(debtsRepositoryProvider);
    try {
      final gone = await repository.deletePayment(payment.id);
      messenger.showMessage(
        tr('Payment deleted.'),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () async {
            try {
              await repository.restorePayment(gone);
            } on Object catch (e) {
              messenger.showError(describeError(e));
            }
          },
        ),
      );
    } on Object catch (e) {
      messenger.showError(describeError(e));
    }
  }

  /// Takes a charge back at once (and the expense it made); the message has an
  /// Undo. Refused when the payments already cover it.
  Future<void> _deleteCharge(
    BuildContext context,
    WidgetRef ref,
    DebtCharge charge,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(debtsRepositoryProvider);
    try {
      final gone = await repository.deleteCharge(charge.id);
      messenger.showMessage(
        tr('Charge deleted.'),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () async {
            try {
              await repository.restoreCharge(gone);
            } on Object catch (e) {
              messenger.showError(describeError(e));
            }
          },
        ),
      );
    } on Object catch (e) {
      messenger.showError(describeError(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(debtProvider(debtId));
    // The page opens with what the list behind it knows, until its own data is
    // there, so the card can fly over.
    final known = loaded.isLoading && !loaded.hasValue
        ? ref
              .watch(debtsProvider)
              .value
              ?.where((d) => d.debt.id == debtId)
              .firstOrNull
        : null;
    final item = known == null ? loaded : AsyncData<DebtItem?>(known);
    final payments =
        ref.watch(debtPaymentsProvider(debtId)).value ?? const <DebtPayment>[];
    final charges =
        ref.watch(debtChargesProvider(debtId)).value ?? const <DebtCharge>[];
    final today = ref.watchNow();

    return item.when(
      loading: () => const LoadingPage(),
      error: (error, _) => ErrorPage(
        message: describeError(error),
        onRetry: () => ref.invalidate(debtProvider(debtId)),
      ),
      data: (debt) {
        if (debt == null) {
          return ErrorPage(message: tr('This loan no longer exists.'));
        }
        final theme = Theme.of(context);
        final colors = context.financeColors;
        final lent = debt.debt.direction == DebtDirection.lent;
        final color = debt.isSettled
            ? theme.colorScheme.onSurfaceVariant
            : (lent ? colors.income : colors.expense);
        final due = debtDueText(debt, today);
        final sameName = (ref.watch(debtsProvider).value ?? const <DebtItem>[])
            .where(
              (i) => personKey(i.debt.person) == personKey(debt.debt.person),
            )
            .length;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                PersonAvatar(debt.debt.person, radius: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    debt.debt.person,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                key: const ValueKey('edit-loan'),
                tooltip: tr('Edit'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(AppRoutes.editDebt(debt.debt.id)),
              ),
              IconButton(
                key: const ValueKey('delete-loan'),
                tooltip: tr('Delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await deleteLoan(context, ref, debt) && context.mounted) {
                    context.pop();
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              CardFlight(
                tag: 'loan-$debtId',
                child: ArtCard(
                  icon: Icons.handshake,
                  tone: BadgeTone.teal,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ProgressRing(
                              key: const ValueKey('loan-ring'),
                              value: debt.progress,
                              color: color,
                              stroke: 8,
                              gap: 6,
                              child: SizedBox.square(
                                dimension: 52,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    localizeDigits(
                                      '${(debt.progress * 100).floor()}%',
                                    ),
                                    key: const ValueKey('loan-percent'),
                                    style: theme.textTheme.titleMedium?.tabular
                                        .copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    debtDirectionText(debt.debt.direction),
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      formatPoisha(debt.remaining),
                                      key: const ValueKey('remaining'),
                                      style: theme
                                          .textTheme
                                          .displaySmall
                                          ?.tabular
                                          .copyWith(
                                            color: color,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    lent
                                        ? tr('left to get back')
                                        : tr('left to pay back'),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const SizedBox(height: 8),
                        Text(
                          tr('Paid {paid} of {total}', {
                            'paid': formatPoisha(debt.paid),
                            'total': formatPoisha(debt.total),
                          }),
                          key: const ValueKey('paid-of-total'),
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (debt.charged > 0)
                          Text(
                            tr('Includes {amount} of charges', {
                              'amount': formatPoisha(debt.charged),
                            }),
                            key: const ValueKey('charged-text'),
                            style: theme.textTheme.bodySmall,
                          ),
                        const SizedBox(height: 8),
                        Text(
                          (lent
                                  ? tr('Lent on {date}')
                                  : tr('Borrowed on {date}'))
                              .replaceAll(
                                '{date}',
                                DateFormat('d MMM yyyy')
                                    .format(debt.debt.openedOn),
                              ),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (due != null)
                          Text(
                            due,
                            key: const ValueKey('due-text'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: debt.isOverdue(today)
                                  ? colors.expense
                                  : null,
                            ),
                          ),
                        if (debt.debt.note.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(debt.debt.note),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (!debt.isSettled) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        key: const ValueKey('add-payment'),
                        onPressed: () => addLoanPayment(context, debt),
                        icon: const Icon(Icons.add),
                        label: Text(tr('Add a payment')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        key: const ValueKey('mark-paid'),
                        onPressed: () => markLoanPaid(context, ref, debt),
                        icon: const Icon(Icons.done_all),
                        label: Text(tr('All paid')),
                      ),
                    ),
                  ],
                ),
                if (lent) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const ValueKey('remind'),
                    onPressed: () => shareLoanReminder(
                      context,
                      ref,
                      name: debt.debt.person,
                      amount: debt.remaining,
                      dueOn: debt.debt.dueOn,
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: Text(tr('Send a reminder')),
                  ),
                ],
              ],
              if (!lent)
                TextButton.icon(
                  key: const ValueKey('add-charge'),
                  onPressed: () => addLoanCharge(context, debt),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(tr('Add a late fee or charge')),
                ),
              if (!debt.isSettled)
                PayoffCard(remaining: debt.remaining, lent: lent, today: today),
              if (sameName > 1)
                TextButton.icon(
                  key: const ValueKey('see-person'),
                  onPressed: () =>
                      context.push(AppRoutes.debtPerson(debt.debt.person)),
                  icon: const Icon(Icons.people_outline),
                  label: Text(
                    tr('Everything with {name}', {'name': debt.debt.person}),
                  ),
                ),
              if (charges.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(tr('Charges'), style: theme.textTheme.titleSmall),
                for (final charge in charges)
                  ListTile(
                    key: ValueKey('charge-${charge.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatPoisha(charge.amount)),
                    subtitle: Text(
                      [
                        debtChargeKindLabel(charge.kind),
                        DateFormat('d MMM yyyy').format(charge.chargedOn),
                        if (charge.note.isNotEmpty) charge.note,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      key: ValueKey('delete-charge-${charge.id}'),
                      tooltip: tr('Delete'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteCharge(context, ref, charge),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Text(tr('Payments'), style: theme.textTheme.titleSmall),
              if (payments.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    tr('No payments yet.'),
                    key: const ValueKey('no-payments'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              for (final payment in payments)
                ListTile(
                  key: ValueKey('payment-${payment.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(formatPoisha(payment.amount)),
                  subtitle: Text(
                    [
                      DateFormat('d MMM yyyy').format(payment.paidOn),
                      if (payment.note.isNotEmpty)
                        noteLabel(payment.note, ofLoan: true),
                    ].join(' · '),
                  ),
                  trailing: IconButton(
                    key: ValueKey('delete-payment-${payment.id}'),
                    tooltip: tr('Delete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deletePayment(context, ref, payment),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
