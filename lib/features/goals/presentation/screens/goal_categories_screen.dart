import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/scroll_aware_fab.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/goals/presentation/providers/goals_providers.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_category_dialog.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_icons.dart';

/// The goal categories: make, rename, change the icon of, and delete them.
/// Deleting one leaves its goals without a category, with Undo.
class GoalCategoriesScreen extends ConsumerWidget {
  const GoalCategoriesScreen({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    GoalCategory category,
  ) async {
    final repository = ref.read(goalsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final deleted = await repository.deleteCategory(category.id);
      if (deleted == null) return;
      messenger.showMessage(
        tr('"{name}" deleted', {'name': category.name}),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () => repository.restoreCategory(deleted),
        ),
      );
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = Text(tr('Goal categories'));
    final goals = ref.watch(goalsProvider).value ?? const [];
    return ScrollAwareFabScope(
      child: Scaffold(
        appBar: AppBar(title: title),
        floatingActionButton: ScrollAwareFab(
          child: FloatingActionButton.extended(
            key: const ValueKey('new-goal-category'),
            onPressed: () => showGoalCategoryDialog(context),
            icon: const Icon(Icons.add),
            label: Text(tr('New category')),
          ),
        ),
        body: ref
            .watch(goalCategoriesProvider)
            .when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(message: describeError(error)),
              data: (categories) {
                if (categories.isEmpty) {
                  return EmptyState(
                    icon: Icons.category_outlined,
                    tone: BadgeTone.orange,
                    title: tr('No goal categories yet'),
                    message: tr(
                      'Group your goals, like Emergency fund, Hajj & Umrah or '
                      'Wedding.',
                    ),
                    action: FilledButton(
                      onPressed: () => showGoalCategoryDialog(context),
                      child: Text(tr('New category')),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    for (final category in categories)
                      ListTile(
                        key: ValueKey('goal-category-${category.id}'),
                        leading: IconBadge(
                          goalIconData(category.icon),
                          tone: BadgeTone.orange,
                        ),
                        title: Text(category.name),
                        subtitle: Text(
                          tr('{n} goals', {
                            'n': goals
                                .where((g) => g.goal.categoryId == category.id)
                                .length,
                          }),
                        ),
                        onTap: () =>
                            showGoalCategoryDialog(context, initial: category),
                        trailing: IconButton(
                          key: ValueKey('delete-goal-category-${category.id}'),
                          tooltip: tr('Delete'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(context, ref, category),
                        ),
                      ),
                  ],
                );
              },
            ),
      ),
    );
  }
}
