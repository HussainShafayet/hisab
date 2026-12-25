import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/features/help/presentation/screens/help_screen.dart';
import 'package:hishab/features/help/domain/guide.dart';
import 'package:hishab/features/help/domain/guide_content.dart';
import 'package:hishab/features/settings/presentation/feature_texts.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';

/// One page of the guide.
class GuideTopicScreen extends ConsumerWidget {
  const GuideTopicScreen({required this.topicId, super.key});

  final String topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topic = guideTopicById(guideTopics, topicId);
    if (topic == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Help & guide'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              tr('That page of the guide was not found.'),
              key: const ValueKey('guide-missing'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final route = topic.route;
    final feature = topic.feature;
    final away =
        feature != null && !ref.watch(featuresProvider).contains(feature);

    return Scaffold(
      appBar: AppBar(title: Text(tr(topic.title))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              GlossBadge(
                color: guideTone(topic.group).color,
                radius: 26,
                child: Icon(topic.icon),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  tr(topic.summary),
                  key: const ValueKey('guide-summary'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          for (final section in topic.sections) ...[
            const SizedBox(height: 24),
            Text(
              tr(section.heading),
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final (i, point) in section.points.indexed)
              _Point(text: tr(point), number: section.steps ? i + 1 : null),
          ],
          if (away) ...[
            const SizedBox(height: 24),
            Card(
              key: const ValueKey('guide-off'),
              color: colors.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('{name} starts in {mode}. It is off now.', {
                        'name': tr(topic.title),
                        'mode': modeTitle(feature.startsIn),
                      }),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const ValueKey('guide-turn-on'),
                      onPressed: () => turnFeatureOn(ref, feature),
                      child: Text(tr('Turn on')),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (route != null) ...[
            const SizedBox(height: 24),
            FilledButton.tonalIcon(
              key: const ValueKey('guide-open'),
              icon: const Icon(Icons.open_in_new),
              label: Text(tr('Open {name}', {'name': tr(topic.title)})),
              onPressed: () => route.startsWith('${AppRoutes.more}/')
                  ? context.push(route)
                  : context.go(route),
            ),
          ],
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.text, this.number});

  final String text;

  /// The step number, or null for a bullet.
  final int? number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (number != null)
            CircleAvatar(
              radius: 12,
              backgroundColor: colors.secondaryContainer,
              child: Text(
                '$number',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 8, right: 4),
              child: Icon(Icons.circle, size: 7, color: colors.primary),
            ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}
