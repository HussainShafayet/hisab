import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/features/transactions/domain/entry_step.dart';

/// The bottom of the entry form: what went wrong or what will be saved, and
/// the buttons. While something is missing there is one button, which names it
/// and goes there.
class EntrySaveBar extends StatelessWidget {
  const EntrySaveBar({
    required this.step,
    required this.error,
    required this.sentence,
    required this.saving,
    required this.isEditing,
    required this.onNext,
    required this.onSave,
    required this.onSaveAndNew,
    super.key,
  });

  /// What is still missing.
  final EntryStep step;
  final String? error;
  final String? sentence;
  final bool saving;
  final bool isEditing;
  final VoidCallback onNext;
  final VoidCallback onSave;
  final VoidCallback onSaveAndNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = this.error;
    final sentence = this.sentence;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  error,
                  key: const ValueKey('form-error'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              )
            else if (sentence != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  sentence,
                  key: const ValueKey('entry-sentence'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.tabular.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (step != EntryStep.ready)
              FilledButton.icon(
                key: const ValueKey('entry-next'),
                // Quiet while the amount is still to be typed.
                style: step == EntryStep.amount
                    ? FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                      )
                    : null,
                onPressed: saving ? null : onNext,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: Text(switch (step) {
                  EntryStep.amount => tr('Write the amount'),
                  EntryStep.account => tr('Choose account'),
                  EntryStep.toAccount => tr('Choose where it goes'),
                  EntryStep.category ||
                  EntryStep.ready => tr('Choose a category'),
                }),
              )
            else if (isEditing)
              FilledButton(
                onPressed: saving ? null : onSave,
                child: Text(tr('Save changes')),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('save-and-new'),
                      onPressed: saving ? null : onSaveAndNew,
                      child: Text(tr('Save & new')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: saving ? null : onSave,
                      child: Text(tr('Save')),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
