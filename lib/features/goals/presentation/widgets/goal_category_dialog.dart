import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/goals/presentation/providers/goals_providers.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_icons.dart';

/// Makes a goal category, or changes [initial]: a name (with one-tap picks
/// when new) and an icon. Saves it and returns its id; null when cancelled.
Future<int?> showGoalCategoryDialog(
  BuildContext context, {
  GoalCategory? initial,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _GoalCategoryDialog(initial: initial),
  );
}

class _GoalCategoryDialog extends ConsumerStatefulWidget {
  const _GoalCategoryDialog({this.initial});

  final GoalCategory? initial;

  @override
  ConsumerState<_GoalCategoryDialog> createState() =>
      _GoalCategoryDialogState();
}

class _GoalCategoryDialogState extends ConsumerState<_GoalCategoryDialog> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late String _icon = widget.initial?.icon ?? defaultGoalIcon;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(goalsRepositoryProvider);
    try {
      final initial = widget.initial;
      final int id;
      if (initial == null) {
        id = await repository.createCategory(name: _name.text, icon: _icon);
      } else {
        await repository.updateCategory(
          initial.id,
          name: _name.text,
          icon: _icon,
        );
        id = initial.id;
      }
      if (mounted) Navigator.of(context).pop(id);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taken = {
      for (final c in ref.watch(goalCategoriesProvider).value ?? const [])
        c.name.toLowerCase(),
    };
    final picks = [
      for (final pick in goalCategoryPicks)
        if (!taken.contains(pick.$1.toLowerCase())) pick,
    ];
    return AlertDialog(
      title: Text(
        widget.initial == null ? tr('New category') : tr('Edit category'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('goal-category-name'),
              controller: _name,
              autofocus: true,
              maxLength: GoalsRepository.maxCategoryName,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tr('Name')),
              onSubmitted: (_) => _save(),
            ),
            if (widget.initial == null && picks.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (name, icon) in picks)
                    ActionChip(
                      key: ValueKey('goal-category-pick-$name'),
                      avatar: Icon(goalIconData(icon), size: 18),
                      label: Text(name),
                      onPressed: () => setState(() {
                        _name.text = name;
                        _icon = icon;
                      }),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            Text(tr('Icon'), style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final key in goalIcons)
                  ChoiceChip(
                    key: ValueKey('goal-category-icon-$key'),
                    label: Icon(goalIconData(key), size: 22),
                    selected: _icon == key,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _icon = key),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const ValueKey('goal-category-error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('goal-category-save'),
          onPressed: _saving ? null : _save,
          child: Text(tr('Save')),
        ),
      ],
    );
  }
}
