import 'package:flutter/material.dart';
import 'package:hishab/core/theme/tabular_figures.dart';

/// What a form still needs: the words for its button, and the way there.
class FormStep {
  const FormStep(this.label, this.go, {this.quiet = false});

  final String label;
  final VoidCallback go;

  /// The first step, while nothing is typed: a calm button, as the cursor is
  /// most likely in that field already.
  final bool quiet;
}

/// Puts the cursor in [node]. A field scrolled far away is not built, so the
/// form goes back to its [top] first.
void goToField(FocusNode node, {ScrollController? top}) {
  if (node.context?.mounted ?? false) {
    // Asking again brings the keyboard back when only that was closed.
    node
      ..unfocus()
      ..requestFocus();
    return;
  }
  if (top != null && top.hasClients) top.jumpTo(0);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (node.context?.mounted ?? false) node.requestFocus();
  });
}

/// The bottom of a form, the same on all of them: one button that names what is
/// still missing and goes there, and becomes the save button once the form is
/// ready. Above it, in one sentence, what saving does, or what went wrong.
class FormSaveBar extends StatelessWidget {
  const FormSaveBar({
    required this.next,
    required this.saveLabel,
    required this.onSave,
    this.saveKey,
    this.sentence,
    this.error,
    this.saving = false,
    super.key,
  });

  /// Null once the form can be saved.
  final FormStep? next;
  final String saveLabel;
  final VoidCallback onSave;
  final Key? saveKey;
  final String? sentence;
  final String? error;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final step = next;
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
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    key: const ValueKey('form-error'),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ),
              )
            else if (step == null && sentence != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  sentence,
                  key: const ValueKey('form-sentence'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.tabular.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (step != null)
              FilledButton.icon(
                key: const ValueKey('form-next'),
                style: step.quiet
                    ? FilledButton.styleFrom(
                        backgroundColor: scheme.secondaryContainer,
                        foregroundColor: scheme.onSecondaryContainer,
                      )
                    : null,
                onPressed: saving ? null : step.go,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: Text(step.label),
              )
            else
              FilledButton(
                key: saveKey,
                onPressed: saving ? null : onSave,
                child: Text(saveLabel),
              ),
          ],
        ),
      ),
    );
  }
}
