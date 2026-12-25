import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/features/tags/domain/tag.dart';
import 'package:hishab/features/tags/presentation/providers/tags_providers.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';

/// The name above a group of chips.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

/// A tile for something not chosen yet, which opens its chooser.
class ChooseTile extends StatelessWidget {
  const ChooseTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Align(
        alignment: Alignment.centerLeft,
        child: Text(label, overflow: TextOverflow.ellipsis),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(64),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(borderRadius: Corners.card),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
    );
  }
}

/// Three chips for how an expense felt. Tapping the one chosen clears it.
class FeelingChips extends StatelessWidget {
  const FeelingChips({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Feeling? selected;
  final ValueChanged<Feeling?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(Feeling feeling, IconData icon, String label) => ChoiceChip(
      key: ValueKey('feeling-${feeling.name}'),
      avatar: Icon(icon, size: 18),
      label: Text(label),
      selected: selected == feeling,
      showCheckmark: false,
      onSelected: (on) => onChanged(on ? feeling : null),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(tr('How did it feel? (optional)')),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            chip(Feeling.need, Icons.check_circle_outline, tr('Needed')),
            chip(Feeling.want, Icons.favorite_border, tr('Wanted')),
            chip(
              Feeling.regret,
              Icons.sentiment_dissatisfied_outlined,
              tr('Regret'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Chips for the trips and events, to tag an income or expense with one.
class TagChips extends ConsumerWidget {
  const TagChips({
    required this.selectedId,
    required this.onChanged,
    required this.onNew,
    super.key,
  });

  /// How many tags are shown as chips before the rest are left out. The one
  /// chosen is always shown.
  static const _shownTags = 8;

  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(tagsProvider).value ?? const <Tag>[];
    final shown = [
      for (final tag in all.take(_shownTags)) tag,
      for (final tag in all.skip(_shownTags))
        if (tag.id == selectedId) tag,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(tr('Trip or event (optional)')),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final tag in shown)
              FilterChip(
                key: ValueKey('tag-${tag.id}'),
                label: Text(tag.name),
                selected: selectedId == tag.id,
                onSelected: (on) => onChanged(on ? tag.id : null),
              ),
            ActionChip(
              key: const ValueKey('new-tag'),
              avatar: const Icon(Icons.add, size: 18),
              label: Text(tr('New trip or event')),
              onPressed: onNew,
            ),
          ],
        ),
      ],
    );
  }
}

/// Good news under the amount: what was filled in, or that it was saved.
class EntryNotice extends StatelessWidget {
  const EntryNotice(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              key: const ValueKey('form-notice'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
