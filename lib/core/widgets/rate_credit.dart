import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';

/// The credit the dollar rate service (open.er-api.com) asks for on every
/// screen that uses its rates. The words are the service's own, so they are not
/// translated. A tap opens its site.
class RateCredit extends StatelessWidget {
  const RateCredit({super.key});

  static const label = 'Rates By Exchange Rate API';
  static const url = 'https://www.exchangerate-api.com';

  /// See MainActivity: opens an https address in the browser.
  static const channel = MethodChannel('hishab/links');

  /// A phone that cannot open the site gets its address copied instead.
  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await channel.invokeMethod<bool>('open', {'url': url}) ?? false;
    } on Object {
      opened = false;
    }
    if (opened) return;
    await Clipboard.setData(const ClipboardData(text: url));
    messenger.showMessage(tr('Link copied.'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        key: const ValueKey('rate-credit'),
        onPressed: () => _open(context),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: theme.colorScheme.onSurfaceVariant,
          textStyle: theme.textTheme.bodySmall?.copyWith(
            decoration: TextDecoration.underline,
          ),
        ),
        child: const Text(label),
      ),
    );
  }
}
