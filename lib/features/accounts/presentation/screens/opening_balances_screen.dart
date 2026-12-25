import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/save_tick.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_type_ui.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';

/// The start of a new Taka Gelo Koi: what each wallet holds right now, so the
/// balances are true from the first entry on. A card owes money and is set on
/// its own form; an account with entries is made right with a balance audit.
class OpeningBalancesScreen extends ConsumerStatefulWidget {
  const OpeningBalancesScreen({super.key});

  @override
  ConsumerState<OpeningBalancesScreen> createState() =>
      _OpeningBalancesScreenState();
}

class _OpeningBalancesScreenState extends ConsumerState<OpeningBalancesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fields = <int, TextEditingController>{};
  bool _saving = false;

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(Account account) => _fields.putIfAbsent(
    account.id,
    () => TextEditingController(
      text: account.openingBalance == 0
          ? ''
          : poishaToInput(account.openingBalance),
    ),
  );

  Future<void> _save(List<Account> open) async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(accountsRepositoryProvider).setOpeningBalances({
        // A field left empty changes nothing.
        for (final account in open)
          if (_field(account).text.trim().isNotEmpty)
            account.id: parseTakaToPoisha(_field(account).text)!,
      });
      messenger.showMessage(tr('Wallets saved.'));
      if (!mounted) return;
      showSaveTick(context);
      context.pop();
    } on Object catch (e) {
      messenger.showError(describeError(e));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts = ref.watch(accountsProvider(false)).value;
    final used = ref.watch(accountsWithEntriesProvider).value;
    final appBar = AppBar(
      title: Text(tr('What your wallets hold')),
      actions: const [HelpButton('accounts')],
    );
    if (accounts == null || used == null) {
      return Scaffold(appBar: appBar, body: const LoadingView());
    }
    final wallets = [
      for (final AccountWithBalance item in accounts)
        if (!item.account.isCreditCard) item.account,
    ];
    final open = [
      for (final account in wallets)
        if (!used.contains(account.id)) account,
    ];
    final started = [
      for (final account in wallets)
        if (used.contains(account.id)) account,
    ];

    return Scaffold(
      appBar: appBar,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text(
              tr(
                'Type what each one holds right now. Count the cash, and look '
                'at the balance in bKash or the bank. Leave empty what you do '
                'not know.',
              ),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            for (final account in open)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12, right: 12),
                      child: Icon(account.type.icon, color: account.type.color),
                    ),
                    Expanded(
                      child: MoneyFormField(
                        key: ValueKey('opening-${account.id}'),
                        controller: _field(account),
                        label: account.name,
                        isRequired: false,
                        // A bank account can be overdrawn; a wallet cannot.
                        allowNegative: account.type != AccountType.cash,
                      ),
                    ),
                  ],
                ),
              ),
            if (started.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                tr(
                  'These already have entries. To make one right, use its '
                  'balance audit.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              for (final account in started)
                ListTile(
                  key: ValueKey('opening-audit-${account.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: GlossBadge(
                    color: account.type.color,
                    square: true,
                    ink: Colors.white,
                    child: Icon(account.type.icon),
                  ),
                  title: Text(account.name),
                  subtitle: Text(tr('Check the balance')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.auditAccount(account.id)),
                ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('opening-save'),
              onPressed: _saving ? null : () => _save(open),
              child: Text(open.isEmpty ? tr('Done') : tr('Save')),
            ),
          ],
        ),
      ),
    );
  }
}
