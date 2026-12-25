import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/settings_parts.dart';

/// Language, theme and the size of the letters.
class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: tr('Appearance'),
          children: [
            SettingsChoice<AppLanguage>(
              label: tr('Language'),
              keyPrefix: 'language',
              value: preferences.language,
              options: [
                for (final language in AppLanguage.values)
                  (value: language, label: language.nativeName, icon: null),
              ],
              onChanged: (language) =>
                  changePreferences(ref, (p) => p.copyWith(language: language)),
            ),
            SettingsChoice<ThemePreference>(
              label: tr('Theme'),
              keyPrefix: 'theme',
              value: preferences.theme,
              options: [
                (
                  value: ThemePreference.system,
                  label: tr('Same as the phone'),
                  icon: Icons.brightness_auto_outlined,
                ),
                (
                  value: ThemePreference.light,
                  label: tr('Light'),
                  icon: Icons.light_mode_outlined,
                ),
                (
                  value: ThemePreference.dark,
                  label: tr('Dark'),
                  icon: Icons.dark_mode_outlined,
                ),
              ],
              onChanged: (value) =>
                  changePreferences(ref, (p) => p.copyWith(theme: value)),
            ),
          ],
        ),
        SettingsSection(
          title: tr('Text size'),
          children: [
            SettingsChoice<TextSize>(
              label: tr('How big the letters are'),
              hint: tr('On top of the size set in your phone.'),
              keyPrefix: 'text-size',
              value: preferences.textSize,
              onChanged: (value) =>
                  changePreferences(ref, (p) => p.copyWith(textSize: value)),
              options: [
                (value: TextSize.small, label: tr('Small'), icon: null),
                (value: TextSize.normal, label: tr('Normal'), icon: null),
                (value: TextSize.large, label: tr('Large'), icon: null),
                (
                  value: TextSize.extraLarge,
                  label: tr('Extra large'),
                  icon: null,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
