import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';

/// Asks, then merges the categories that are there twice, and says what it
/// did. Used by Categories and by Clean up.
Future<void> tidyCategoriesAfterAsking(
  BuildContext context,
  WidgetRef ref,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Merge doubled categories?')),
      content: Text(
        tr(
          'Two categories with the same name in the same place become one, '
          'and the pocket money of the wife, husband and children moves '
          'into each of them. No transaction is lost: they all move to the '
          'category that stays.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('tidy-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(tr('Merge')),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  try {
    final result = await ref.read(categoryTidyProvider).run();
    if (result.isEmpty) {
      messenger.showMessage(tr('No doubled categories. All is in order.'));
    } else {
      messenger.showMessage(
        tr('{merged} merged, {moved} moved. No transaction was lost.', {
          'merged': result.merged,
          'moved': result.moved,
        }),
      );
    }
  } on Object catch (error) {
    messenger.showError(describeError(error));
  }
}
