import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';

/// The ? at the top of a screen. It opens the guide for that screen, the
/// topic called [topic] (see `guide_content.dart`).
class HelpButton extends StatelessWidget {
  const HelpButton(this.topic, {super.key});

  final String topic;

  @override
  Widget build(BuildContext context) {
    // `tr` reads the language from a global, and a `const` button is not built
    // again when the screen around it is. Without this, a screen that was open
    // when the language changed (Settings, behind Appearance) kept its ? in the
    // old language. Asking for the locale makes this widget depend on it, so
    // it is built again with the new one.
    Localizations.maybeLocaleOf(context);
    return IconButton(
      key: ValueKey('help-$topic'),
      tooltip: tr('How this works'),
      icon: const Icon(Icons.help_outline),
      onPressed: () => context.push(AppRoutes.helpTopic(topic)),
    );
  }
}
