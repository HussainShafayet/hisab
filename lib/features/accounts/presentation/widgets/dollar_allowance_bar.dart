import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/growing_bar.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';

/// How much of a card's dollar allowance is left: a bar, `$275.00 left of
/// $300.00`, and when it starts again. Nothing for an account without an
/// allowance.
class DollarAllowanceBar extends ConsumerWidget {
  const DollarAllowanceBar({
    required this.account,
    this.plain = false,
    super.key,
  });

  final Account account;

  /// On the screen's own ground instead of a coloured card.
  final bool plain;

  static const _amber = Palette.heroLow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowance = ref.watch(dollarAllowancesProvider)[account.id];
    if (allowance == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final warn = plain ? context.financeColors.expense : _amber;
    final caution = plain ? context.financeColors.warning : _amber;
    final strong = allowance.isOver
        ? warn
        : allowance.isNearlyUsed
        ? caution
        : plain
        ? theme.colorScheme.primary
        : Colors.white;
    final style = theme.textTheme.bodySmall?.copyWith(
      color: allowance.isOver
          ? warn
          : plain
          ? theme.colorScheme.onSurfaceVariant
          : Palette.heroSoft,
    );
    final days = allowance.daysUntilReset(ref.read(clockProvider)());

    return Column(
      key: ValueKey('dollar-allowance-${account.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GrowingBar(
          value: allowance.usage,
          minHeight: 5,
          color: strong,
          backgroundColor: plain
              ? theme.colorScheme.surfaceContainerHighest
              : Palette.heroTrack,
        ),
        const SizedBox(height: 4),
        // Two short texts: side by side when there is room, else the second
        // one goes under the first (a narrow card, big letters).
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 2,
          children: [
            Text(
              allowance.isOver
                  ? tr('Over the dollar allowance by {amount}', {
                      'amount': formatUsd(-allowance.left),
                    })
                  : tr('{left} left of {limit}', {
                      'left': formatUsd(allowance.left),
                      'limit': formatUsd(allowance.limit),
                    }),
              key: ValueKey('dollar-left-${account.id}'),
              style: style,
            ),
            if (days != null)
              Text(
                days <= 0
                    ? tr('Starts again today')
                    : plural(
                        days,
                        'Starts again in 1 day',
                        'Starts again in {n} days',
                      ),
                key: ValueKey('dollar-resets-${account.id}'),
                style: style,
              ),
          ],
        ),
      ],
    );
  }
}
