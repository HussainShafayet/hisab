import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';

/// Asks for the name of a new account and whether it counts in the total
/// balance. Returns null when cancelled.
Future<({String name, bool includeInTotal})?> showNewAccountDialog(
  BuildContext context,
) {
  return showDialog<({String name, bool includeInTotal})>(
    context: context,
    builder: (context) => const _NewAccountDialog(),
  );
}

class _NewAccountDialog extends StatefulWidget {
  const _NewAccountDialog();

  @override
  State<_NewAccountDialog> createState() => _NewAccountDialogState();
}

class _NewAccountDialogState extends State<_NewAccountDialog> {
  final _name = TextEditingController();
  bool _includeInTotal = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop((name: name, includeInTotal: _includeInTotal));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('New account')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('new-account-name'),
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: tr('Account name'),
              hintText: tr('For example: Old records'),
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const ValueKey('new-account-in-total'),
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Count it in my total balance')),
            subtitle: Text(
              tr(
                'Turn this off for old records, so your total stays as it is.',
              ),
            ),
            value: _includeInTotal,
            onChanged: (value) => setState(() => _includeInTotal = value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          key: const ValueKey('new-account-save'),
          onPressed: _save,
          child: Text(tr('Create account')),
        ),
      ],
    );
  }
}
