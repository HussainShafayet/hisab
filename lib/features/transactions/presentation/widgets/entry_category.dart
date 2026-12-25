import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/amount_shift.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';

/// A few categories to choose with one tap, and "All" for the rest.
class QuickCategoryGrid extends StatelessWidget {
  const QuickCategoryGrid({
    required this.categories,
    required this.onChosen,
    required this.onAll,
    super.key,
  });

  final List<Category> categories;
  final ValueChanged<int> onChosen;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget tile({
      required Key key,
      required Widget avatar,
      required String label,
      required VoidCallback onTap,
      bool dashed = false,
    }) => Material(
      color: dashed
          ? Colors.transparent
          : theme.colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: Corners.small,
        side: dashed
            ? BorderSide(color: theme.colorScheme.outline)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );

    // Room for two lines of a name, also with big letters.
    final tileHeight = 44 + MediaQuery.textScalerOf(context).scale(32);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView(
          key: const ValueKey('quick-categories'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisExtent: tileHeight,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          children: [
            for (final category in categories)
              tile(
                key: ValueKey('quick-category-${category.id}'),
                avatar: CategoryAvatar(
                  icon: category.icon,
                  color: category.color,
                  radius: 16,
                ),
                label: category.label,
                onTap: () => onChosen(category.id),
              ),
            tile(
              key: const ValueKey('category-field'),
              dashed: true,
              avatar: CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.more_horiz,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              label: tr('All'),
              onTap: onAll,
            ),
          ],
        ),
      ],
    );
  }
}

/// The chosen category of an entry, or the question for one. A tap opens the
/// list.
class EntryCategoryTile extends StatelessWidget {
  const EntryCategoryTile({
    required this.categories,
    required this.selectedId,
    required this.change,
    required this.standing,
    required this.onTap,
    super.key,
  });

  /// Every category of the entry's type, archived ones too.
  final List<Category> categories;
  final int? selectedId;

  /// What the entry adds, in poisha, or null while the amount is covered.
  final int? change;

  /// How the category stands this month, below its name.
  final Widget standing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final byId = {for (final c in categories) c.id: c};
    final Category? selected = byId[selectedId];
    // On a small phone with big letters the pill would leave no room for the
    // name; the line below says the same.
    final media = MediaQuery.of(context);
    final tight = media.size.width / media.textScaler.scale(1) < 260;
    final scheme = theme.colorScheme;
    final change = this.change;

    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('category-field'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  if (selected != null)
                    CategoryAvatar(icon: selected.icon, color: selected.color)
                  else
                    CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.category_outlined,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected == null
                              ? tr('Choose a category')
                              : selected.isArchived
                              ? tr('{name} (archived)', {
                                  'name': categoryPathLabel(selected, byId),
                                })
                              : categoryPathLabel(selected, byId),
                          key: const ValueKey('category-value'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: selected == null
                                ? theme.colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (selected != null) ...[
                    if (!tight && change != null)
                      ChangePill(
                        change: change,
                        color: scheme.onPrimaryContainer,
                        ground: scheme.primaryContainer,
                        textKey: const ValueKey('standing-change'),
                      ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.unfold_more,
                      color: scheme.onSurfaceVariant,
                      semanticLabel: tr('Change'),
                    ),
                  ] else
                    Icon(
                      Icons.search,
                      color: theme.colorScheme.onSurfaceVariant,
                      semanticLabel: tr('Search categories'),
                    ),
                ],
              ),
              standing,
            ],
          ),
        ),
      ),
    );
  }
}

/// Offers to make the category [name] (in English), which is not there yet.
class SuggestedCategoryCard extends StatelessWidget {
  const SuggestedCategoryCard({
    required this.name,
    required this.onMake,
    super.key,
  });

  final String name;
  final VoidCallback onMake;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card.outlined(
        key: const ValueKey('category-suggestion'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Icon(Icons.lightbulb_outline, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('There is no "{name}" category yet.', {'name': tr(name)}),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                key: const ValueKey('make-suggested-category'),
                onPressed: onMake,
                child: Text(tr('Make it')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
