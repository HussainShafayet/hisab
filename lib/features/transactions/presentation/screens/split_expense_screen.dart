import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/presentation/widgets/category_avatar.dart';
import 'package:hishab/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:hishab/features/transactions/domain/expense_split.dart';

/// How a category stands with the parts as they are now.
typedef StandingOf = Widget Function(int categoryId, List<SplitPart> parts);

/// Opens the page that shares one expense over categories, and returns the
/// parts (null when it was left without saving). [total] is null when the
/// amount is not written yet: the parts then make it.
Future<List<SplitPart>?> showSplitExpense(
  BuildContext context, {
  required int? total,
  required List<Category> categories,
  List<int> frequentIds = const [],
  List<SplitPart> parts = const [],
  int? firstCategoryId,
  StandingOf? standingOf,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<List<SplitPart>>(
    fullscreenDialog: true,
    builder: (context) => SplitExpenseScreen(
      total: total,
      categories: categories,
      frequentIds: frequentIds,
      parts: parts,
      firstCategoryId: firstCategoryId,
      standingOf: standingOf,
    ),
  ),
);

class _Part {
  _Part({this.categoryId, int? amount})
    : amount = TextEditingController(
        text: amount == null ? '' : poishaToInput(amount),
      );

  final key = UniqueKey();
  final TextEditingController amount;
  int? categoryId;

  int get poisha => parseTakaToPoisha(amount.text) ?? 0;
}

/// One receipt, several categories: a row for each part with its category and
/// amount, and what is still left to give.
class SplitExpenseScreen extends StatefulWidget {
  const SplitExpenseScreen({
    required this.total,
    required this.categories,
    this.frequentIds = const [],
    this.parts = const [],
    this.firstCategoryId,
    this.standingOf,
    super.key,
  });

  final int? total;
  final List<Category> categories;
  final List<int> frequentIds;
  final List<SplitPart> parts;
  final int? firstCategoryId;
  final StandingOf? standingOf;

  @override
  State<SplitExpenseScreen> createState() => _SplitExpenseScreenState();
}

class _SplitExpenseScreenState extends State<SplitExpenseScreen> {
  late final _parts = widget.parts.isEmpty
      ? [_Part(categoryId: widget.firstCategoryId), _Part()]
      : [
          for (final part in widget.parts)
            _Part(categoryId: part.categoryId, amount: part.amount),
        ];

  /// Rows that were taken off; the last frame may still draw them.
  final _retired = <_Part>[];

  @override
  void dispose() {
    for (final part in [..._parts, ..._retired]) {
      part.amount.dispose();
    }
    super.dispose();
  }

  int get _given => _parts.fold(0, (sum, part) => sum + part.poisha);

  /// What is not given to a part yet; below zero when it is too much.
  int get _left => (widget.total ?? _given) - _given;

  List<(int?, String)> _read() => [
    for (final part in _parts) (part.categoryId, part.amount.text.trim()),
  ];

  late final List<(int?, String)> _start;

  @override
  void initState() {
    super.initState();
    _start = _read();
  }

  /// Leaving asks first when something was changed here.
  Future<void> _leave() async {
    if (listEquals(_read(), _start) || await confirmDiscard(context)) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  bool get _ready =>
      _left == 0 &&
      _parts.length >= 2 &&
      _parts.every((part) => part.categoryId != null && part.poisha > 0);

  Future<void> _chooseCategory(_Part part) async {
    FocusScope.of(context).unfocus();
    final pick = await showCategoryPicker(
      context,
      title: tr('Expense category'),
      categories: widget.categories,
      frequentIds: widget.frequentIds,
      selectedId: part.categoryId,
      allowAdd: false,
    );
    if (pick is CategoryPicked && mounted) {
      setState(() => part.categoryId = pick.id);
    }
  }

  /// The parts that have a category, whatever is typed in them so far.
  List<SplitPart> get _soFar => [
    for (final part in _parts)
      if (part.categoryId case final id?) (categoryId: id, amount: part.poisha),
  ];

  void _giveRest(_Part part) => setState(() {
    part.amount.text = poishaToInput(part.poisha + _left);
  });

  Widget _row(BuildContext context, int index, _Part part) {
    final theme = Theme.of(context);
    Category? category;
    for (final c in widget.categories) {
      if (c.id == part.categoryId) category = c;
    }
    return Card(
      key: part.key,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            key: ValueKey('split-category-$index'),
            leading: category == null
                ? CircleAvatar(
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.category_outlined,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : CategoryAvatar(icon: category.icon, color: category.color),
            title: Text(category?.label ?? tr('Choose a category')),
            trailing: _parts.length > 2
                ? IconButton(
                    key: ValueKey('split-remove-$index'),
                    tooltip: tr('Remove this part'),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      _parts.remove(part);
                      _retired.add(part);
                    }),
                  )
                : const Icon(Icons.expand_more),
            onTap: () => _chooseCategory(part),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: MoneyFormField(
              key: ValueKey('split-amount-$index'),
              controller: part.amount,
              label: tr('Amount'),
              isRequired: false,
              onChanged: (_) => setState(() {}),
            ),
          ),
          if ((part.categoryId, widget.standingOf) case (
            final id?,
            final standingOf?,
          ))
            Padding(
              key: ValueKey('split-standing-$index'),
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: standingOf(id, _soFar),
            ),
          if (_left > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                key: ValueKey('split-rest-$index'),
                onPressed: () => _giveRest(part),
                child: Text(
                  tr('Put the {amount} left here', {
                    'amount': formatPoisha(_left),
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final left = _left;
    final (String status, Color color) = left > 0
        ? (
            tr('{amount} left to give', {'amount': formatPoisha(left)}),
            theme.colorScheme.onSurfaceVariant,
          )
        : left < 0
        ? (
            tr('{amount} too much', {'amount': formatPoisha(-left)}),
            theme.colorScheme.error,
          )
        : widget.total == null
        ? (tr('The parts make the amount.'), theme.colorScheme.onSurfaceVariant)
        : (tr('It adds up.'), theme.colorScheme.primary);

    return PopScope<List<SplitPart>>(
      canPop: listEquals(_read(), _start),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(tr('Split over categories'))),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatPoisha(widget.total ?? _given),
                            style: theme.textTheme.headlineMedium?.tabular,
                          ),
                          Text(
                            status,
                            key: const ValueKey('split-status'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final (index, part) in _parts.indexed)
                      _row(context, index, part),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: TextButton.icon(
                          key: const ValueKey('split-add'),
                          onPressed: () => setState(() => _parts.add(_Part())),
                          icon: const Icon(Icons.add),
                          label: Text(tr('Add a part')),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('split-done'),
                    onPressed: _ready
                        ? () => Navigator.of(context).pop([
                            for (final part in _parts)
                              (
                                categoryId: part.categoryId!,
                                amount: part.poisha,
                              ),
                          ])
                        : null,
                    child: Text(tr('Done')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// On the form, in the place of the category: the parts of the split, with a
/// tap to change them and a cross to go back to one category.
class SplitSummary extends StatelessWidget {
  const SplitSummary({
    required this.parts,
    required this.categories,
    required this.onTap,
    required this.onClear,
    this.standingOf,
    super.key,
  });

  final List<SplitPart> parts;
  final List<Category> categories;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final StandingOf? standingOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final byId = {for (final c in categories) c.id: c};
    return Material(
      key: const ValueKey('split-summary'),
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Split in {n}', {'n': parts.length}),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('split-clear'),
                    tooltip: tr('Back to one category'),
                    icon: const Icon(Icons.close),
                    onPressed: onClear,
                  ),
                ],
              ),
              for (final part in parts) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 4, 12, 4),
                  child: Row(
                    children: [
                      if (byId[part.categoryId] case final category?)
                        CategoryAvatar(
                          icon: category.icon,
                          color: category.color,
                          radius: 14,
                        ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(byId[part.categoryId]?.label ?? '')),
                      const SizedBox(width: 8),
                      // A long amount in big letters shrinks to fit.
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            formatPoisha(part.amount),
                            style: theme.textTheme.bodyMedium?.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (standingOf case final standingOf?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(36, 0, 8, 8),
                    child: standingOf(part.categoryId, parts),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
