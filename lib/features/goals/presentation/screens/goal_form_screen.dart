import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/goals/presentation/providers/goals_providers.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_category_dialog.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_hint.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_icons.dart';
import 'package:hishab/features/goals/presentation/widgets/goal_scene.dart';

/// Makes a goal, or edits the one with [goalId].
class GoalFormScreen extends ConsumerWidget {
  const GoalFormScreen({
    this.goalId,
    this.prefillName,
    this.prefillDay,
    this.prefillIcon,
    super.key,
  });

  final int? goalId;

  /// For a new goal: the name, the day and the icon to start with.
  final String? prefillName;
  final DateTime? prefillDay;
  final String? prefillIcon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = goalId;
    if (id == null) {
      return _GoalForm(
        prefillName: prefillName,
        prefillDay: prefillDay,
        prefillIcon: prefillIcon,
      );
    }
    final title = Text(tr('Edit goal'));
    return ref
        .watch(goalsProvider)
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: title),
            body: const LoadingView(),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(title: title),
            body: ErrorView(message: describeError(error)),
          ),
          data: (list) {
            final goal = list.where((g) => g.goal.id == id).firstOrNull;
            return goal == null
                ? Scaffold(
                    appBar: AppBar(title: title),
                    body: ErrorView(message: tr('This goal no longer exists.')),
                  )
                : _GoalForm(initial: goal.goal, saved: goal.saved);
          },
        );
  }
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({
    this.initial,
    this.saved = 0,
    this.prefillName,
    this.prefillDay,
    this.prefillIcon,
  });

  final SavingsGoal? initial;

  /// What is put aside for it already (editing only).
  final int saved;
  final String? prefillName;
  final DateTime? prefillDay;
  final String? prefillIcon;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.initial?.name ?? widget.prefillName ?? '',
  );
  late final _target = TextEditingController(
    text: widget.initial == null ? '' : poishaToInput(widget.initial!.target),
  );
  late DateTime? _day = widget.initial?.targetDate ?? widget.prefillDay;
  late String _icon =
      widget.initial?.icon ??
      (goalIcons.contains(widget.prefillIcon)
          ? widget.prefillIcon!
          : defaultGoalIcon);
  late int? _categoryId = widget.initial?.categoryId;
  final _nameFocus = FocusNode();
  final _targetFocus = FocusNode();
  final _scroll = ScrollController();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  /// A goal still on the plain icon takes its category's icon.
  void _chooseCategory(GoalCategory? category) => setState(() {
    _categoryId = category?.id;
    if (category != null && _icon == defaultGoalIcon) _icon = category.icon;
  });

  Future<void> _newCategory() async {
    final id = await showGoalCategoryDialog(context);
    if (id == null || !mounted) return;
    final made =
        (await ref.read(goalsRepositoryProvider).watchCategories().first)
            .where((c) => c.id == id)
            .firstOrNull;
    if (mounted) _chooseCategory(made);
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _nameFocus.dispose();
    _targetFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final today = dateOnly(ref.read(clockProvider)());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day != null && !_day!.isBefore(today)
          ? _day!
          : today.add(const Duration(days: 30)),
      firstDate: today,
      lastDate: DateTime(today.year + 30),
    );
    if (picked != null && mounted) setState(() => _day = dateOnly(picked));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(goalsRepositoryProvider);
    final target = parseTakaToPoisha(_target.text)!;
    try {
      if (_isEditing) {
        await repository.updateGoal(
          widget.initial!.id,
          name: _name.text,
          target: target,
          targetDate: _day,
          icon: _icon,
          categoryId: _categoryId,
        );
      } else {
        await repository.createGoal(
          name: _name.text,
          target: target,
          targetDate: _day,
          icon: _icon,
          categoryId: _categoryId,
        );
      }
      if (mounted) context.pop();
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
    }
  }

  /// What is still missing, in the order of the form.
  FormStep? get _next {
    if (_name.text.trim().isEmpty) {
      return FormStep(
        tr('Say what it is for'),
        () => goToField(_nameFocus, top: _scroll),
        quiet: true,
      );
    }
    if ((parseTakaToPoisha(_target.text) ?? 0) <= 0) {
      return FormStep(
        tr('Write the target'),
        () => goToField(_targetFocus, top: _scroll),
      );
    }
    return null;
  }

  /// What the goal asks for, from the target and the day chosen.
  String? _sentence() {
    final target = parseTakaToPoisha(_target.text) ?? 0;
    if (target <= 0) return null;
    return goalHint(
      GoalWithSaved(
        goal: SavingsGoal(
          id: 0,
          name: _name.text,
          target: target,
          targetDate: _day,
          icon: _icon,
          createdAt: ref.read(clockProvider)(),
        ),
        saved: widget.saved,
      ),
      ref.read(clockProvider)(),
    );
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([_name, _target]);

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(snapshot: _snapshot, child: _buildForm(context));

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(goalCategoriesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tr('Edit goal') : tr('New goal')),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  GoalScene(
                    name: _name.text,
                    target: parseTakaToPoisha(_target.text),
                    icon: _icon,
                    saved: widget.saved,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const ValueKey('goal-name'),
                    controller: _name,
                    focusNode: _nameFocus,
                    textInputAction: TextInputAction.next,
                    onEditingComplete: _targetFocus.requestFocus,
                    onChanged: (_) => setState(() {}),
                    autofocus: !_isEditing,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: tr('What are you saving for?'),
                      hintText: tr('Laptop, Eid, trip...'),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? tr('Enter a name.')
                        : null,
                  ),
                  const SizedBox(height: 8),
                  MoneyFormField(
                    key: const ValueKey('goal-target'),
                    controller: _target,
                    focusNode: _targetFocus,
                    label: tr('Target'),
                    helperText: tr('How much you want to have in the end.'),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                  const SizedBox(height: 16),
                  DayField(
                    key: const ValueKey('goal-day'),
                    label: tr('Reach it by (optional)'),
                    value: _day,
                    onPick: _pickDay,
                    onClear: () => setState(() => _day = null),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      tr(
                        'With a day, Taka Gelo Koi tells you how much to put aside '
                        'each month.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(tr('Category'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const ValueKey('goal-category-none'),
                        label: Text(tr('None')),
                        selected: !categories.any((c) => c.id == _categoryId),
                        onSelected: (_) => _chooseCategory(null),
                      ),
                      for (final category in categories)
                        ChoiceChip(
                          key: ValueKey('goal-category-chip-${category.id}'),
                          avatar: Icon(goalIconData(category.icon), size: 18),
                          label: Text(category.name),
                          selected: _categoryId == category.id,
                          onSelected: (_) => _chooseCategory(category),
                        ),
                      ActionChip(
                        key: const ValueKey('goal-category-add'),
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(tr('New category')),
                        onPressed: _newCategory,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(tr('Icon'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final key in goalIcons)
                        ChoiceChip(
                          key: ValueKey('goal-icon-$key'),
                          label: Icon(goalIconData(key), size: 22),
                          selected: _icon == key,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _icon = key),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          FormSaveBar(
            next: _next,
            sentence: _sentence(),
            error: _error,
            saving: _saving,
            saveLabel: _isEditing ? tr('Save changes') : tr('Add goal'),
            saveKey: const ValueKey('goal-save'),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}
