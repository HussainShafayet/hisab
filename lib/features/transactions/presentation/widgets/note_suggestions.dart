import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/features/transactions/domain/note_suggestion.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';

/// Notes written before, to tap instead of typing them again.
class NoteSuggestions extends ConsumerWidget {
  const NoteSuggestions({
    required this.controller,
    required this.type,
    required this.onUse,
    super.key,
  });

  /// The note being typed.
  final TextEditingController controller;
  final TransactionType type;
  final ValueChanged<PastNote> onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final past = ref.watch(pastNotesProvider).value;
    if (past == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final suggestions = suggestNotes(past, controller.text, type: type);
        if (suggestions.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            key: const ValueKey('note-suggestions'),
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (index, suggestion) in suggestions.indexed)
                ActionChip(
                  key: ValueKey('note-suggestion-$index'),
                  label: Text(suggestion.note),
                  onPressed: () => onUse(suggestion),
                ),
            ],
          ),
        );
      },
    );
  }
}
