import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/core/widgets/swipe_background.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/presentation/widgets/debt_actions.dart';
import 'package:hishab/features/debts/presentation/widgets/debt_tile.dart';

/// A loan in a list. Tap opens it, a long press shows quick actions, and an
/// open one can be swiped: right to add a payment, left to mark it all paid
/// (which can be undone).
class LoanListItem extends ConsumerWidget {
  const LoanListItem({
    required this.item,
    required this.today,
    this.showPerson = true,
    super.key,
  });

  final DebtItem item;
  final DateTime today;
  final bool showPerson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tile = CardFlight(
      tag: 'loan-${item.debt.id}',
      child: DebtTile(
        key: ValueKey('debt-${item.debt.id}'),
        item: item,
        today: today,
        showPerson: showPerson,
        onTap: () => context.push(AppRoutes.debt(item.debt.id)),
        onLongPress: () => showLoanActions(context, ref, item),
      ),
    );
    if (item.isSettled) return tile;

    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('swipe-${item.debt.id}'),
      background: SwipeBackground(
        color: scheme.primaryContainer,
        iconColor: scheme.onPrimaryContainer,
        icon: Icons.add,
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: SwipeBackground(
        color: scheme.tertiaryContainer,
        iconColor: scheme.onTertiaryContainer,
        icon: Icons.done_all,
        alignment: Alignment.centerRight,
      ),
      // Both swipes do their thing and snap back; the list updates on its own.
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await addLoanPayment(context, item);
        } else {
          await markLoanPaid(context, ref, item);
        }
        return false;
      },
      child: tile,
    );
  }
}
