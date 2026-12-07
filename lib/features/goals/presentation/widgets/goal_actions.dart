import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/goals/presentation/providers/goals_providers.dart';

/// Deletes [item] at once, with no question, and says so: the message has an
/// Undo that puts the goal back with its list of savings. No account is
/// touched. Returns true when it was deleted.
Future<bool> deleteGoalWithUndo(
  BuildContext context,
  WidgetRef ref,
  GoalWithSaved item,
) async {
  final repository = ref.read(goalsRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final deleted = await repository.deleteGoal(item.goal.id);
    if (deleted == null) return false;
    messenger.showMessage(
      tr('"{name}" deleted', {'name': item.goal.name}),
      duration: undoDuration,
      action: SnackBarAction(
        label: tr('Undo'),
        onPressed: () => repository.restoreGoal(deleted),
      ),
    );
    return true;
  } on Object catch (error) {
    messenger.showError(describeError(error));
    return false;
  }
}
