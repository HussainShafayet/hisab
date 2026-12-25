import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/settings/presentation/providers/income_privacy_providers.dart';

/// Stands in place of the amount of an income that was opened to change or copy
/// while income is hidden: dots, and an eye that shows it. The amount is not
/// touched while it stays covered.
class MaskedAmount extends ConsumerWidget {
  const MaskedAmount({required this.onShow, super.key});

  final VoidCallback onShow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: Corners.card,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hiddenAmountText,
                key: const ValueKey('masked-amount'),
                style: theme.textTheme.headlineMedium?.tabular.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('show-amount'),
              tooltip: tr('Show the amount'),
              icon: const Icon(Icons.visibility_outlined),
              onPressed: () async {
                final income = ref.read(incomeRevealProvider.notifier);
                if (await income.allowed() && context.mounted) onShow();
              },
            ),
          ],
        ),
      ),
    );
  }
}
