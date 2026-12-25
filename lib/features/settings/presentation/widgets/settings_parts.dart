import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Saves a change of the preferences.
Future<void> changePreferences(
  WidgetRef ref,
  AppPreferences Function(AppPreferences current) change,
) => ref.read(settingsRepositoryProvider).update(change);

/// A titled group of settings in a card.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

typedef SettingsOption<T> = ({T value, String label, IconData? icon});

/// A setting with a few choices, shown as chips that wrap instead of
/// squeezing on a narrow screen or with large text.
class SettingsChoice<T> extends StatelessWidget {
  const SettingsChoice({
    required this.label,
    required this.keyPrefix,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint,
    super.key,
  });

  final String label;
  final String? hint;
  final String keyPrefix;
  final T value;
  final List<SettingsOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          if (hint != null)
            Text(
              hint!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in options)
                ChoiceChip(
                  key: ValueKey('$keyPrefix-${(option.value as Enum).name}'),
                  showCheckmark: false,
                  avatar: option.icon == null
                      ? null
                      : Icon(option.icon, size: 18),
                  label: Text(option.label),
                  selected: option.value == value,
                  onSelected: (_) => onChanged(option.value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
