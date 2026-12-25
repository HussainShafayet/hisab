import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/progress_ring.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/features/goals/domain/festival.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/goals/presentation/widgets/festival_actions.dart';
import 'package:intl/intl.dart';

/// A coming festival: how many days are left and, below, either how far its
/// fund has come (a tap opens it) or a button to start one.
class FestivalTile extends ConsumerWidget {
  const FestivalTile({
    required this.item,
    required this.today,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 10),
    this.compact = false,
    super.key,
  });

  final UpcomingFestival item;
  final DateTime today;
  final EdgeInsetsGeometry margin;

  /// One short row, for the list on Savings goals: no question, a smaller
  /// icon and the button beside the name.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fund = item.fund;
    final isEid = item.festival != Festival.pohelaBoishakh;
    final date = DateFormat.MMMd().format(item.date);
    // A day the person set is not a guess any more.
    final when = isEstimated(item.festival) && !item.isChosen
        ? tr('About {date}', {'date': date})
        : date;
    final days = item.daysLeft == 0
        ? festivalGreeting(item.festival)
        : tr('{n} days to go', {'n': item.daysLeft});

    final menu = PopupMenuButton<FestivalAction>(
      key: ValueKey('festival-menu-${item.festival.name}'),
      onSelected: (action) => doFestivalAction(context, ref, item, action),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: FestivalAction.changeDate,
          child: Text(tr('Change the date')),
        ),
        if (item.isChosen)
          PopupMenuItem(
            value: FestivalAction.usualDate,
            child: Text(tr('Use the usual date')),
          ),
        if (fund != null) ...[
          PopupMenuItem(
            value: FestivalAction.editFund,
            child: Text(tr('Edit fund')),
          ),
          PopupMenuItem(
            value: FestivalAction.deleteFund,
            child: Text(tr('Delete fund')),
          ),
        ],
        PopupMenuItem(
          value: FestivalAction.hide,
          child: Text(tr('Hide this festival')),
        ),
      ],
    );
    void startFund() => context.push(
      AppRoutes.newGoalFor(
        name: festivalFundName(item.festival, item.date),
        day: item.date,
      ),
    );
    final daysText = Text(
      days,
      key: ValueKey('festival-days-${item.festival.name}'),
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.primary,
      ),
    );

    if (compact) {
      return Card(
        key: ValueKey('festival-${item.festival.name}'),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: fund == null
              ? null
              : () => context.push(AppRoutes.goal(fund.goal.id)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _ringed(
                      theme,
                      GlossBadge(
                        color: BadgeTone.purple.color,
                        radius: 16,
                        child: Icon(
                          isEid ? Icons.mosque : Icons.celebration,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            festivalName(item.festival),
                            style: theme.textTheme.titleSmall,
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              Text(
                                when,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              daysText,
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (fund == null) ...[
                      const SizedBox(width: 8),
                      // Narrow, so the name and the days keep their line.
                      FilledButton.tonal(
                        key: ValueKey('festival-start-${item.festival.name}'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          textStyle: theme.textTheme.labelMedium,
                        ),
                        onPressed: startFund,
                        child: Text(tr('Start a fund')),
                      ),
                    ],
                    menu,
                  ],
                ),
                if (fund != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _fund(context, theme, fund),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      key: ValueKey('festival-${item.festival.name}'),
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: fund == null
            ? null
            : () => context.push(AppRoutes.goal(fund.goal.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _ringed(
                    theme,
                    GlossBadge(
                      color: BadgeTone.purple.color,
                      child: Icon(isEid ? Icons.mosque : Icons.celebration),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          festivalName(item.festival),
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          when,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  daysText,
                  menu,
                ],
              ),
              const SizedBox(height: 12),
              if (fund != null)
                ..._fund(context, theme, fund)
              else
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          'How much will you need for shopping, salami and '
                          'guests?',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      key: ValueKey('festival-start-${item.festival.name}'),
                      onPressed: startFund,
                      child: Text(tr('Start a fund')),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The badge, in a ring of how far the fund has come when there is one.
  Widget _ringed(ThemeData theme, Widget badge) {
    final fund = item.fund;
    return fund == null
        ? badge
        : ProgressRing(
            value: fund.fraction,
            color: theme.colorScheme.primary,
            child: badge,
          );
  }

  /// What the fund holds, and what to do next.
  List<Widget> _fund(
    BuildContext context,
    ThemeData theme,
    GoalWithSaved fund,
  ) => [
    Text(
      tr('{saved} of {target}', {
        'saved': formatPoisha(fund.saved),
        'target': formatPoisha(fund.goal.target),
      }),
      style: theme.textTheme.bodyMedium?.tabular,
    ),
    Text(
      fund.isReached
          ? tr('The fund is ready!')
          : fund.perMonth(today) == null
          ? tr('{amount} still to put aside', {
              'amount': formatPoisha(fund.left),
            })
          : tr('Put aside {amount} a month', {
              'amount': formatPoisha(fund.perMonth(today)!),
            }),
      key: ValueKey('festival-hint-${item.festival.name}'),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  ];
}
