import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/discard_guard.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/debts/presentation/widgets/day_field.dart';
import 'package:hishab/features/investments/data/investments_repository.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/investments/presentation/providers/investments_providers.dart';
import 'package:intl/intl.dart';

/// Adds an investment, or changes the name, note and start day of one.
class InvestmentFormScreen extends ConsumerWidget {
  const InvestmentFormScreen({this.investmentId, super.key});

  /// Null to add a new one.
  final int? investmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = investmentId;
    if (id == null) return const _InvestmentForm();

    final items = ref.watch(investmentsProvider);
    return items.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: describeError(error),
          onRetry: () => ref.invalidate(investmentsProvider),
        ),
      ),
      data: (list) {
        final found = list.where((i) => i.investment.id == id).firstOrNull;
        if (found == null) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(message: tr('Investment not found.')),
          );
        }
        return _InvestmentForm(initial: found.investment);
      },
    );
  }
}

class _InvestmentForm extends ConsumerStatefulWidget {
  const _InvestmentForm({this.initial});

  final Investment? initial;

  @override
  ConsumerState<_InvestmentForm> createState() => _InvestmentFormState();
}

class _InvestmentFormState extends ConsumerState<_InvestmentForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _note = TextEditingController(text: widget.initial?.note);
  late DateTime _startedOn =
      widget.initial?.startedOn ?? dateOnly(ref.read(clockProvider)());
  final _nameFocus = FocusNode();
  final _scroll = ScrollController();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _nameFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final today = dateOnly(ref.read(clockProvider)());
    final picked = await showDatePicker(
      context: context,
      initialDate: _startedOn.isAfter(today) ? today : _startedOn,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null && mounted) {
      setState(() => _startedOn = dateOnly(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = ref.read(investmentsRepositoryProvider);
    try {
      if (_isEditing) {
        await repository.updateInvestment(
          widget.initial!.id,
          name: _name.text,
          note: _note.text,
          startedOn: _startedOn,
        );
        if (mounted) context.pop();
      } else {
        final id = await repository.createInvestment(
          name: _name.text,
          note: _note.text,
          startedOn: _startedOn,
        );
        // Straight to the page where the money is added.
        if (mounted) context.pushReplacement(AppRoutes.investment(id));
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = describeError(e);
          _saving = false;
        });
      }
    }
  }

  /// What is still missing.
  FormStep? get _next => _name.text.trim().isEmpty
      ? FormStep(
          tr('Write the name'),
          () => goToField(_nameFocus, top: _scroll),
          quiet: true,
        )
      : null;

  /// The top of the form: the investment as a young plant, with its name and
  /// the day it started.
  Widget _scene(ThemeData theme) {
    final name = _name.text.trim();
    return FormPreview(
      color: theme.colorScheme.primary,
      child: Row(
        children: [
          GlossBadge(
            color: theme.colorScheme.primary,
            radius: 28,
            child: const Icon(Icons.spa, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? tr('Your investment') : name,
                  key: const ValueKey('investment-scene-name'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: name.isEmpty
                        ? theme.colorScheme.onSurfaceVariant
                        : null,
                  ),
                ),
                Text(
                  tr('Growing since {date}', {
                    'date': DateFormat('d MMM yyyy').format(_startedOn),
                  }),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// What the text fields held on opening, to tell if anything was typed.
  late final _snapshot = TextSnapshot([_name, _note]);

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(snapshot: _snapshot, child: _buildForm(context));

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tr('Edit investment') : tr('New investment')),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  _scene(theme),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const ValueKey('investment-name'),
                    controller: _name,
                    focusNode: _nameFocus,
                    onChanged: (_) => setState(() {}),
                    autofocus: !_isEditing,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        InvestmentsRepository.maxNameLength,
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: tr('Name'),
                      helperText: tr('Like "Rahim\'s shop" or "Poultry farm".'),
                    ),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? tr('Enter a name')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const ValueKey('investment-form-note'),
                    controller: _note,
                    maxLength: InvestmentsRepository.maxNoteLength,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: tr('Note (optional)'),
                      helperText: tr('Who you are in it with, what share.'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DayField(
                    label: tr('Started on'),
                    value: _startedOn,
                    onPick: _pickDay,
                  ),
                ],
              ),
            ),
            FormSaveBar(
              next: _next,
              sentence: _isEditing
                  ? null
                  : tr('Next, write how much you put in.'),
              error: _error,
              saving: _saving,
              saveLabel: _isEditing ? tr('Save changes') : tr('Add investment'),
              saveKey: const ValueKey('investment-form-save'),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}
