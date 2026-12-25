import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/scroll_aware_fab.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/goals/domain/festival.dart';
import 'package:hishab/features/goals/domain/festival_settings.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/goals/presentation/providers/goals_providers.dart';
import 'package:hishab/features/goals/presentation/widgets/festival_tile.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_actions.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_icons.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_tile.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';

/// The things being saved up for, with how far each one has come.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider);
    final today = ref.watchNow();

    return ScrollAwareFabScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Savings goals')),
          actions: [
            IconButton(
              key: const ValueKey('goal-categories'),
              tooltip: tr('Goal categories'),
              icon: const Icon(Icons.category_outlined),
              onPressed: () => context.push(AppRoutes.goalCategories),
            ),
            const HelpButton('goals'),
          ],
        ),
        floatingActionButton: ScrollAwareFab(
          child: FloatingActionButton.extended(
            onPressed: () => context.push(AppRoutes.newGoal),
            icon: const Icon(Icons.add),
            label: Text(tr('New goal')),
          ),
        ),
        body: goals.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: describeError(error),
            onRetry: () => ref.invalidate(goalsProvider),
          ),
          data: (list) {
            final settings =
                ref.watch(festivalSettingsProvider).value ??
                const FestivalSettings();
            final festivals = upcomingFestivals(
              today,
              list,
              settings: settings,
            );
            final hiddenCount = settings.hidden.length;
            if (list.isEmpty) {
              return ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 96),
                children: [
                  _Festivals(
                    festivals: festivals,
                    today: today,
                    hiddenCount: hiddenCount,
                  ),
                  SizedBox(
                    height: 400,
                    child: EmptyState(
                      icon: Icons.flag_outlined,
                      tone: BadgeTone.orange,
                      title: tr('No goals yet'),
                      message: tr(
                        'Save up for a laptop, a trip or Eid. Set a target and '
                        'put money aside a little at a time.',
                      ),
                      action: FilledButton(
                        onPressed: () => context.push(AppRoutes.newGoal),
                        child: Text(tr('New goal')),
                      ),
                    ),
                  ),
                ],
              );
            }
            final categories =
                ref.watch(goalCategoriesProvider).value ?? const [];
            var index = 0;
            Widget tile(GoalWithSaved item) => arriving(
              ++index,
              CardFlight(
                tag: 'goal-${item.goal.id}',
                child: GoalTile(
                  key: ValueKey('goal-${item.goal.id}'),
                  item: item,
                  today: today,
                  onTap: () => context.push(AppRoutes.goal(item.goal.id)),
                  onEdit: () => context.push(AppRoutes.editGoal(item.goal.id)),
                  onDelete: () => deleteGoalWithUndo(context, ref, item),
                ),
              ),
            );
            return ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [
                // The person's own goals first; the festivals are ideas.
                arriving(0, _Summary(goals: list)),
                for (final group in groupGoals(list, categories))
                  if (group.category == null &&
                      group.goals.length == list.length)
                    for (final item in group.goals) tile(item)
                  else ...[
                    _GroupHeader(category: group.category),
                    for (final item in group.goals) tile(item),
                  ],
                const SizedBox(height: 8),
                _Festivals(
                  festivals: festivals,
                  today: today,
                  hiddenCount: hiddenCount,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The name of a goal category above its goals; "Other goals" for the rest.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.category});

  final GoalCategory? category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = this.category;
    return Padding(
      key: ValueKey('goal-group-${category?.id ?? 'none'}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(
            category == null
                ? Icons.folder_open_outlined
                : goalIconData(category.icon),
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            category?.name ?? tr('Other goals'),
            style: theme.textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

/// The festivals coming up, each with its fund or a button to start one, and
/// a way to bring back the ones that were hidden.
class _Festivals extends ConsumerWidget {
  const _Festivals({
    required this.festivals,
    required this.today,
    required this.hiddenCount,
  });

  final List<UpcomingFestival> festivals;
  final DateTime today;
  final int hiddenCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    if (festivals.isEmpty && hiddenCount == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(tr('Coming up'), style: theme.textTheme.titleSmall),
        ),
        for (final item in festivals)
          FestivalTile(item: item, today: today, compact: true),
        if (festivals.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              tr('The days of Eid are a guess: the moon decides.'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (hiddenCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: TextButton.icon(
              key: const ValueKey('show-hidden-festivals'),
              onPressed: () =>
                  ref.read(festivalSettingsRepositoryProvider).showAll(),
              icon: const Icon(Icons.visibility_outlined),
              label: Text(
                plural(
                  hiddenCount,
                  'Show 1 hidden festival',
                  'Show {n} hidden festivals',
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// All the goals together: what is put aside of what they want.
class _Summary extends StatelessWidget {
  const _Summary({required this.goals});

  final List<GoalWithSaved> goals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = totalSaved(goals);
    final target = totalTarget(goals);
    final reached = goals.where((g) => g.isReached).length;

    return ArtCard(
      icon: Icons.flag,
      tone: BadgeTone.orange,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Put aside so far'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              formatPoisha(saved),
              key: const ValueKey('goals-saved'),
              style: theme.textTheme.headlineSmall?.tabular.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              tr('of {target} in {goals}, {reached} reached', {
                'target': formatPoisha(target),
                'goals': plural(goals.length, '1 goal', '{n} goals'),
                'reached': reached,
              }),
              key: const ValueKey('goals-summary'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'This money stays in your accounts. Goals only remind you what '
                'it is for.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
