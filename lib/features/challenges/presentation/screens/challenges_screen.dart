import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/core/widgets/scroll_aware_fab.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/challenges/presentation/providers/challenges_providers.dart';
import 'package:hishab/features/challenges/presentation/widgets/challenge_tile.dart';
import 'package:hishab/features/fun/domain/badges.dart';
import 'package:hishab/features/fun/presentation/celebrate.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';

/// The spending challenges: the ones running, the ones coming and the ones
/// that are over.
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  bool _checkedWins = false;

  /// The finished ones, past the newest few, are folded away until asked for.
  bool _showAllFinished = false;

  @override
  void initState() {
    super.initState();
    // A challenge that was won since the last visit gets its confetti, once.
    ref.listenManual(challengesProvider, (_, next) {
      final list = next.value;
      if (list == null || _checkedWins) return;
      _checkedWins = true;
      ref
          .read(challengesRepositoryProvider)
          .takeNewWins(list, ref.read(clockProvider)())
          .then((cheer) {
            if (cheer && mounted) celebrate(context, ref);
          });
    }, fireImmediately: true);
  }

  /// Deletes at once, with no question: the message has an Undo that puts
  /// the challenge back. Spending is not touched.
  Future<void> _delete(ChallengeItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(challengesRepositoryProvider);
    try {
      final deleted = await repository.delete(item.challenge.id);
      if (deleted == null) return;
      messenger.showMessage(
        tr('Challenge deleted'),
        duration: undoDuration,
        action: SnackBarAction(
          label: tr('Undo'),
          onPressed: () => repository.restore(deleted),
        ),
      );
    } on Object catch (error) {
      messenger.showError(describeError(error));
    }
  }

  /// How many finished challenges show before the rest are folded away. The
  /// same challenge run again and again (and missed) made a long red list.
  static const _finishedShown = 5;

  bool _foldable(String title, List<ChallengeItem> group) =>
      title == tr('Finished') && group.length > _finishedShown;

  List<ChallengeItem> _visible(String title, List<ChallengeItem> group) =>
      _foldable(title, group) && !_showAllFinished
      ? group.take(_finishedShown).toList()
      : group;

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(challengesProvider);
    final today = ref.watchNow();

    return ScrollAwareFabScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Challenges')),
          actions: const [HelpButton('challenges')],
        ),
        floatingActionButton: ScrollAwareFab(
          child: FloatingActionButton.extended(
            key: const ValueKey('new-challenge'),
            onPressed: () => context.push(AppRoutes.newChallenge),
            icon: const Icon(Icons.add),
            label: Text(tr('New challenge')),
          ),
        ),
        body: items.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: describeError(error),
            onRetry: () => ref.invalidate(challengesProvider),
          ),
          data: (list) {
            if (list.isEmpty) {
              return EmptyState(
                icon: Icons.timer_outlined,
                tone: BadgeTone.orange,
                title: tr('No challenges yet'),
                message: tr(
                  'Dare yourself: a week without rickshaw, or a month under a '
                  'limit. Takka will be watching.',
                ),
                action: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed: () => context.push(AppRoutes.newChallenge),
                      child: Text(tr('New challenge')),
                    ),
                    const SizedBox(height: 8),
                    const _Suggestions(),
                  ],
                ),
              );
            }
            List<ChallengeItem> inState(Set<ChallengeState> states) => [
              for (final item in list)
                if (states.contains(item.stateOn(today))) item,
            ];
            final sections = [
              (tr('Running now'), inState({ChallengeState.active})),
              (tr('Coming up'), inState({ChallengeState.upcoming})),
              (
                tr('Finished'),
                inState({ChallengeState.won, ChallengeState.broken}),
              ),
            ];

            // Nothing running or coming: offer a fresh start above the past.
            final idle = sections[0].$2.isEmpty && sections[1].$2.isEmpty;
            var arrived = 0;
            return ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              children: [
                _Wins(won: inState({ChallengeState.won}).length),
                if (idle) const _Suggestions(),
                for (final (title, group) in sections)
                  if (group.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    for (final item in _visible(title, group))
                      arriving(
                        arrived++,
                        ChallengeTile(
                          item: item,
                          today: today,
                          onEdit: () => context.push(
                            AppRoutes.editChallenge(item.challenge.id),
                          ),
                          onDelete: () => _delete(item),
                        ),
                      ),
                    if (_foldable(title, group))
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: TextButton(
                            key: const ValueKey('finished-toggle'),
                            onPressed: () => setState(
                              () => _showAllFinished = !_showAllFinished,
                            ),
                            child: Text(
                              _showAllFinished
                                  ? tr('Show fewer')
                                  : tr('Show all {n} finished', {
                                      'n': group.length,
                                    }),
                            ),
                          ),
                        ),
                      ),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// How many challenges are won, and how many more wins bring the next
/// challenge badge. A tap opens the badges.
class _Wins extends StatelessWidget {
  const _Wins({required this.won});

  final int won;

  String _nextBadge() {
    final next = nextChallengeBadge(won);
    if (next == null) return tr('Every challenge badge is yours.');
    final badge = badgeTitle(next.badge);
    if (won == 0) {
      return tr('Win one for the {badge} badge.', {'badge': badge});
    }
    return next.left == 1
        ? tr('One more win for the {badge} badge.', {'badge': badge})
        : tr('{n} more wins for the {badge} badge.', {
            'n': next.left,
            'badge': badge,
          });
  }

  @override
  Widget build(BuildContext context) {
    return ArtCard(
      icon: Icons.military_tech,
      tone: BadgeTone.gold,
      iconSize: 72,
      key: const ValueKey('challenge-wins'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),

      child: ListTile(
        leading: const Icon(Icons.military_tech_outlined),
        title: Text(
          won == 0
              ? tr('No challenge won yet')
              : plural(won, '1 challenge won', '{n} challenges won'),
        ),
        subtitle: Text(_nextBadge()),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.badges),
      ),
    );
  }
}

/// Ready challenges, one tap from the filled in form.
class _Suggestions extends ConsumerWidget {
  const _Suggestions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = {
      for (final c in ref.watch(categoriesProvider(false)).value ?? const [])
        c.name.toLowerCase(),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Try one'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final preset in challengePresets(ref.read(clockProvider)()))
                // A preset about a category needs that category.
                if (preset.categoryName == null ||
                    names.contains(preset.categoryName!.toLowerCase()))
                  ActionChip(
                    key: ValueKey('suggest-${preset.id.name}'),
                    avatar: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(preset.label),
                    onPressed: () => context.push(
                      AppRoutes.newChallengeFrom(preset.id.name),
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
