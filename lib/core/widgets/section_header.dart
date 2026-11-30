import 'package:flutter/material.dart';

/// A heading between the cards of a screen, with one thing to do beside it.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    this.actionLabel,
    this.onAction,
    this.actionKey,
    super.key,
  });

  final String title;

  /// Left out when there is nothing to do here.
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (label != null)
            TextButton(key: actionKey, onPressed: onAction, child: Text(label)),
        ],
      ),
    );
  }
}
