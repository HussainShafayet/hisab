import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/choice_cell.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/status_pages.dart';
import 'package:hishab/features/categories/data/categories_repository.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/domain/parent_suggestion.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/categories/presentation/widgets/category_icon_picker.dart';
import 'package:hishab/features/categories/presentation/widgets/category_picker_sheet.dart';

final _banglaLetters = RegExp('[\u0980-\u09FF]');

/// Creates a category, or edits the one with [categoryId]. When creating,
/// [initialType] and [initialParentId] pre-fill the form (used by
/// "Add sub-category").
class CategoryFormScreen extends ConsumerWidget {
  const CategoryFormScreen({
    this.categoryId,
    this.initialType,
    this.initialParentId,
    super.key,
  });

  final int? categoryId;
  final CategoryType? initialType;
  final int? initialParentId;

  bool get _isEditing => categoryId != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = Text(_isEditing ? tr('Edit category') : tr('New category'));

    // Archived categories are included so we can tell whether a category has
    // sub-categories and find a parent that was archived later.
    return ref
        .watch(categoriesProvider(true))
        .when(
          loading: () => LoadingPage(title: title),
          error: (error, _) => ErrorPage(
            title: title,
            message: describeError(error),
            onRetry: () => ref.invalidate(categoriesProvider(true)),
          ),
          data: (all) {
            Category? find(int? id) {
              for (final category in all) {
                if (category.id == id) return category;
              }
              return null;
            }

            final initial = find(categoryId);
            if (_isEditing && initial == null) {
              return ErrorPage(
                title: title,
                message: tr('This category no longer exists.'),
              );
            }
            return _CategoryForm(
              all: all,
              initial: initial,
              presetParent: find(initialParentId),
              presetType: initialType,
            );
          },
        );
  }
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({
    required this.all,
    this.initial,
    this.presetParent,
    this.presetType,
  });

  /// Every category, archived ones included.
  final List<Category> all;

  /// The category being edited, or null when creating.
  final Category? initial;

  /// Parent chosen by "Add sub-category", when creating.
  final Category? presetParent;
  final CategoryType? presetType;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _openedName);

  /// The name as the form shows it on opening: in Bangla for one the app
  /// knows, as it was typed for one with a Bangla name in the field below.
  late final String? _openedName = switch (widget.initial) {
    null => null,
    final c when ownBanglaName(c.name) != null => c.name,
    final c => c.label,
  };
  late final _bangla = TextEditingController(
    text: switch (widget.initial) {
      null => null,
      final c => ownBanglaName(c.name),
    },
  );
  late CategoryType _type =
      widget.initial?.type ??
      widget.presetParent?.type ??
      widget.presetType ??
      CategoryType.expense;
  late int? _parentId = widget.initial != null
      ? widget.initial!.parentId
      : widget.presetParent?.id;
  late String _icon =
      widget.initial?.icon ?? widget.presetParent?.icon ?? 'category';
  late int _color =
      widget.initial?.color ??
      widget.presetParent?.color ??
      defaultCategoryColor;
  final _nameFocus = FocusNode();
  final _scroll = ScrollController();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  late final Map<int, Category> _byId = {for (final c in widget.all) c.id: c};

  @override
  void dispose() {
    _name.dispose();
    _bangla.dispose();
    _nameFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final repository = ref.read(categoriesRepositoryProvider);
    try {
      // A new category's id goes back to whoever opened the form, so a
      // transaction being entered can pick it right away.
      int? createdId;
      if (_isEditing) {
        await repository.updateCategory(
          widget.initial!.id,
          name: _nameToSave,
          banglaName: _asksBangla ? _bangla.text : '',
          parentId: _parentId,
          icon: _icon,
          color: _color,
        );
      } else {
        createdId = await repository.createCategory(
          name: _nameToSave,
          banglaName: _asksBangla ? _bangla.text : null,
          type: _type,
          parentId: _parentId,
          icon: _icon,
          color: _color,
        );
      }
      if (mounted) context.pop(createdId);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
    }
  }

  /// A category the app made is shown in Bangla but saved in English: its
  /// Bangla name, typed or left as it was, means that category. So saving
  /// without a change keeps the name, and a second one is refused.
  String get _nameToSave {
    final typed = _name.text.trim();
    final initial = widget.initial;
    if (initial != null && _openedName == typed) return initial.name;
    for (final c in widget.all) {
      if (c.type == _type && c.parentId == _parentId && c.label == typed) {
        return c.name;
      }
    }
    return typed;
  }

  /// Whether to ask for the name in Bangla: not when the app knows it, nor when
  /// it is in Bangla already. One that was given stays in sight.
  bool get _asksBangla {
    final typed = _name.text.trim();
    if (typed.isEmpty || _banglaLetters.hasMatch(typed)) return false;
    return _bangla.text.trim().isNotEmpty || knownBanglaName(typed) == null;
  }

  /// The name as the lists will show it, in the language of the app.
  String get _shownName {
    final bangla = _bangla.text.trim();
    return isBangla && _asksBangla && bangla.isNotEmpty
        ? bangla
        : _name.text.trim();
  }

  /// Categories of the chosen type this one can go inside, in tree order:
  /// not itself or anything inside it, nothing archived, nothing that would
  /// make the tree too deep. The current parent stays on the list even if it
  /// has been archived since.
  List<Category> get _parentOptions {
    final ofType = widget.all.where((c) => c.type == _type);
    return [
      for (final c in flattenCategoryTree(buildCategoryTree(ofType)))
        if (c.id == _parentId ||
            categoryParentProblem(
                  all: widget.all,
                  type: _type,
                  parentId: c.id,
                  categoryId: widget.initial?.id,
                ) ==
                null)
          c,
    ];
  }

  /// The group the typed name probably belongs in, while no group is chosen
  /// yet. Never when editing: a category that exists is already placed.
  Category? get _suggestion => _isEditing || _parentId != null
      ? null
      : suggestParent(name: _name.text, type: _type, all: widget.all);

  /// Opens the sheet to choose which category this one goes inside.
  Future<void> _chooseParent() async {
    final pick = await showCategoryPicker(
      context,
      title: tr('Put it inside'),
      categories: _parentOptions,
      selectedId: _parentId,
      topLevelLabel: tr('Top level (not inside another)'),
      allowAdd: false,
    );
    if (!mounted) return;
    switch (pick) {
      case CategoryPicked(:final id):
        setState(() => _parentId = id);
      case CategoryTopLevelChosen():
        setState(() => _parentId = null);
      case CategoryAddRequested() || null:
        break;
    }
  }

  String get _parentLabel {
    final parent = _byId[_parentId];
    if (parent == null) return tr('Top level');
    final path = categoryPathLabel(parent, _byId);
    return parent.isArchived ? tr('{name} (archived)', {'name': path}) : path;
  }

  /// What is still missing.
  FormStep? get _next => _name.text.trim().isEmpty
      ? FormStep(
          tr('Write the name'),
          () => goToField(_nameFocus, top: _scroll),
          quiet: true,
        )
      : null;

  String? _sentence() {
    if (_isEditing) return null;
    final name = _shownName;
    return _parentId == null
        ? tr('{name} becomes a group of its own.', {'name': name})
        : tr('{name} goes inside {place}.', {
            'name': name,
            'place': _parentLabel,
          });
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([_name, _bangla]);

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(snapshot: _snapshot, child: _buildForm(context));

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final typedName = _shownName;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tr('Edit category') : tr('New category')),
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
                  // How the category will look in lists.
                  FormPreview(
                    key: const ValueKey('category-preview'),
                    color: Color(_color),
                    child: Row(
                      children: [
                        CategoryAvatar(icon: _icon, color: _color, radius: 28),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                typedName.isEmpty
                                    ? tr('Category name')
                                    : typedName,
                                key: const ValueKey('preview-name'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: typedName.isEmpty
                                      ? theme.colorScheme.onSurfaceVariant
                                      : null,
                                ),
                              ),
                              Text(
                                _parentId == null
                                    ? (_type == CategoryType.income
                                          ? tr('Income · top level')
                                          : tr('Expense · top level'))
                                    : tr('Inside {place}', {
                                        'place': _parentLabel,
                                      }),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    focusNode: _nameFocus,
                    autofocus: !_isEditing,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        CategoriesRepository.maxNameLength,
                      ),
                    ],
                    decoration: InputDecoration(labelText: tr('Name')),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? tr('Enter a name')
                        : null,
                  ),
                  // One place in the list for what comes and goes: a child
                  // more would move the icon picker and empty its search.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_asksBangla)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: TextFormField(
                            key: const ValueKey('category-bangla-name'),
                            controller: _bangla,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(
                                CategoriesRepository.maxNameLength,
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText: tr('Name in Bangla (optional)'),
                              helperText: tr(
                                'Shown when the app is in Bangla.',
                              ),
                              helperMaxLines: 2,
                            ),
                          ),
                        ),
                      if (_suggestion case final suggested?)
                        _ParentSuggestionBanner(
                          parent: suggested,
                          onApply: () => setState(() {
                            _parentId = suggested.id;
                            // A new category looks like the group it joins.
                            if (_icon == 'category') _icon = suggested.icon;
                            if (_color == defaultCategoryColor) {
                              _color = suggested.color;
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SegmentedButton<CategoryType>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: CategoryType.expense,
                        label: Text(tr('Expense')),
                      ),
                      ButtonSegment(
                        value: CategoryType.income,
                        label: Text(tr('Income')),
                      ),
                    ],
                    selected: {_type},
                    // The type of an existing category never changes, because
                    // old transactions depend on it.
                    onSelectionChanged: _isEditing
                        ? null
                        : (selection) => setState(() {
                            _type = selection.first;
                            _parentId = null;
                          }),
                  ),
                  if (_isEditing)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        tr(
                          'The type of an existing category cannot be changed.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  InkWell(
                    key: const ValueKey('parent-field'),
                    onTap: _chooseParent,
                    borderRadius: Corners.small,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: tr('Inside'),
                        helperText: tr(
                          'The bigger group it belongs to, like Food for '
                          'Fuchka. Leave it at top level to start a new group.',
                        ),
                        helperMaxLines: 3,
                        suffixIcon: Icon(Icons.unfold_more),
                      ),
                      child: Text(
                        _parentLabel,
                        key: const ValueKey('parent-value'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(tr('Icon'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  CategoryIconPicker(
                    value: _icon,
                    onChanged: (key) => setState(() => _icon = key),
                  ),
                  const SizedBox(height: 24),
                  Text(tr('Color'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final color in categoryColors)
                        ChoiceCell(
                          key: ValueKey('color-${color.toRadixString(16)}'),
                          label: colorName(color),
                          selected: _color == color,
                          onTap: () => setState(() => _color = color),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Color(color),
                              shape: BoxShape.circle,
                            ),
                          ),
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
            saveLabel: _isEditing ? tr('Save changes') : tr('Add category'),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

/// "Looks like it goes inside Food", with a button to put it there.
class _ParentSuggestionBanner extends StatelessWidget {
  const _ParentSuggestionBanner({required this.parent, required this.onApply});

  final Category parent;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        key: const ValueKey('parent-suggestion'),
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: Corners.small,
        ),
        child: OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  size: 18,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    tr('Looks like it goes inside {place}.', {
                      'place': parent.label,
                    }),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            TextButton(
              key: const ValueKey('parent-suggestion-apply'),
              onPressed: onApply,
              child: Text(tr('Put it there')),
            ),
          ],
        ),
      ),
    );
  }
}
