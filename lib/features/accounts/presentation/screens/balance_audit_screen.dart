import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/features/reminders/reminder_sync.dart';
import 'package:hishab/core/widgets/save_tick.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tabular_figures.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/balance_audit.dart';
import 'package:hishab/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:hishab/features/accounts/presentation/providers/balance_audit_providers.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/providers/transactions_providers.dart';
import 'package:hishab/features/transactions/presentation/widgets/transaction_tile.dart';
import 'package:intl/intl.dart';

/// How many entries are listed under "since the last check".
const _listed = 50;

/// Counts what an account really holds, compares it with what is written, and
/// helps to find the entry behind a difference.
class BalanceAuditScreen extends ConsumerStatefulWidget {
  const BalanceAuditScreen({required this.accountId, super.key});

  final int accountId;

  @override
  ConsumerState<BalanceAuditScreen> createState() => _BalanceAuditScreenState();
}

class _BalanceAuditScreenState extends ConsumerState<BalanceAuditScreen> {
  final _amount = TextEditingController();

  /// How many of each note, by its taka.
  final _notes = <int, int>{};
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _countNote(int note, String text) {
    setState(() {
      _notes[note] = int.tryParse(text) ?? 0;
      _amount.text = poishaToInput(notesTotal(_notes));
    });
  }

  Future<void> _save(int counted, {required bool adjust}) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(balanceAuditRepositoryProvider)
          .check(
            widget.accountId,
            counted: counted,
            at: ref.read(clockProvider)(),
            adjust: adjust,
          );
      messenger.showMessage(
        adjust ? tr('Balance adjusted and check saved.') : tr('Check saved.'),
      );
      if (!mounted) return;
      // The next count reminder moves with this check.
      ref.invalidate(reminderSyncProvider);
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
    final today = dateOnly(ref.read(clockProvider)());
    final item = ref
        .watch(accountsProvider(true))
        .value
        ?.where((a) => a.account.id == widget.accountId)
        .firstOrNull;
    final audits = ref.watch(balanceAuditsProvider(widget.accountId)).value;
    // All of them: an entry typed in today may be dated long ago.
    final entries = ref.watch(
      transactionsInRangeProvider((
        start: DateTime(2000),
        end: DateTime(today.year + 2),
      )),
    );
    final appBar = AppBar(
      title: Text(tr('Balance audit')),
      actions: const [HelpButton('accounts')],
    );
    final items = entries.value;
    if (item == null || audits == null || items == null) {
      return Scaffold(appBar: appBar, body: const LoadingView());
    }

    final counted = parseTakaToPoisha(_amount.text);
    final difference = counted == null ? null : counted - item.balance;
    final since = auditSince(audits, today);
    final recent = auditEntries(
      items,
      accountId: widget.accountId,
      since: since,
    );
    final clues = difference == null
        ? const <AuditClue>[]
        : auditClues(
            items,
            accountId: widget.accountId,
            difference: difference,
            since: since,
            now: today,
          );

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    Widget tile(TransactionItem entry) => TransactionTile(
      key: ValueKey('audit-entry-${entry.id}'),
      item: entry,
      showDate: true,
      onTap: () => context.push(AppRoutes.editTransaction(entry.id)),
    );

    return Scaffold(
      appBar: appBar,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('How much is really in {name}?', {
                    'name': item.account.name,
                  }),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                MoneyFormField(
                  key: const ValueKey('audit-amount'),
                  controller: _amount,
                  label: tr('What you have'),
                  isRequired: false,
                  // A bank account can be overdrawn; a wallet cannot.
                  allowNegative: item.account.type != AccountType.cash,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          if (item.account.type == AccountType.cash)
            ExpansionTile(
              key: const ValueKey('audit-notes'),
              leading: const Icon(Icons.payments_outlined),
              title: Text(tr('Count the notes')),
              shape: const Border(),
              // The counts stay while it is closed.
              maintainState: true,
              childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final note in takaNotes)
                  _NoteRow(
                    note: note,
                    count: _notes[note] ?? 0,
                    onChanged: (text) => _countNote(note, text),
                  ),
              ],
            ),
          if (counted != null && difference != null)
            _Result(
              written: item.balance,
              counted: counted,
              onSave: _saving ? null : () => _save(counted, adjust: false),
              onAdjust: _saving ? null : () => _save(counted, adjust: true),
              onAdd: item.account.isArchived
                  ? null
                  : () => context.push(
                      AppRoutes.addMissing(
                        widget.accountId,
                        type: difference < 0
                            ? TransactionType.expense.name
                            : TransactionType.income.name,
                        amount: difference.abs(),
                      ),
                    ),
            ),
          if (clues.isNotEmpty) ...[
            heading(tr('Check these first')),
            for (final clue in clues) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  _reason(clue),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: context.financeColors.warning,
                  ),
                ),
              ),
              TransactionTile(
                key: ValueKey('audit-clue-${clue.item.id}'),
                item: clue.item,
                showDate: true,
                onTap: () =>
                    context.push(AppRoutes.editTransaction(clue.item.id)),
              ),
            ],
          ],
          heading(
            audits.isEmpty
                ? tr('The last 30 days')
                : tr('Since the last check'),
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(tr('Nothing written on this account.')),
            )
          else ...[
            for (final entry in recent.take(_listed)) tile(entry),
            if (recent.length > _listed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  tr('And {n} older ones.', {'n': recent.length - _listed}),
                ),
              ),
          ],
          if (audits.isNotEmpty) ...[
            heading(tr('Earlier checks')),
            for (final audit in audits)
              ListTile(
                dense: true,
                leading: Icon(
                  audit.matched
                      ? Icons.check_circle_outline
                      : Icons.tune_outlined,
                ),
                title: Text(
                  localizeDigits(DateFormat('d MMM yyyy').format(audit.at)),
                ),
                subtitle: Text(
                  audit.matched
                      ? tr('It matched: {amount}', {
                          'amount': formatPoisha(audit.counted),
                        })
                      : _differenceText(audit.difference),
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _reason(AuditClue clue) => switch (clue.kind) {
    AuditClueKind.twice => tr('Written twice?'),
    AuditClueKind.sameAmount => tr('The same amount as the difference'),
    AuditClueKind.otherWallet =>
      clue.item.type == TransactionType.income
          ? tr('On another account: did the money come here?')
          : tr('On another account: was it paid from here?'),
    AuditClueKind.future => tr('Dated after today, and counted already'),
  };
}

/// "৳300.00 is missing" or "৳300.00 more than written".
String _differenceText(int difference) {
  final args = {'amount': formatPoisha(difference.abs())};
  return difference < 0
      ? tr('{amount} is missing', args)
      : tr('{amount} more than written', args);
}

/// One note and how many of it there are.
class _NoteRow extends StatelessWidget {
  const _NoteRow({
    required this.note,
    required this.count,
    required this.onChanged,
  });

  final int note;
  final int count;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              localizeDigits('৳$note ×'),
              style: theme.textTheme.titleSmall?.tabular,
            ),
          ),
          SizedBox(
            width: 88,
            child: TextField(
              key: ValueKey('note-$note'),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              textAlign: TextAlign.center,
              decoration: const InputDecoration(isDense: true, hintText: '0'),
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              count == 0 ? '' : formatPoisha(note * count * 100),
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// What was counted against what is written, and what to do about it.
class _Result extends StatelessWidget {
  const _Result({
    required this.written,
    required this.counted,
    required this.onSave,
    required this.onAdjust,
    required this.onAdd,
  });

  final int written;
  final int counted;
  final VoidCallback? onSave;
  final VoidCallback? onAdjust;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final difference = counted - written;
    final matched = difference == 0;

    Widget line(String label, int amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            formatPoisha(amount),
            style: theme.textTheme.titleSmall?.tabular,
          ),
        ],
      ),
    );

    return Card(
      key: const ValueKey('audit-result'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line(tr('Written in Hishab'), written),
            line(tr('What you have'), counted),
            const Divider(height: 24),
            // Read out as soon as the count changes it.
            Semantics(
              liveRegion: true,
              child: Text(
                matched ? tr('It matches') : _differenceText(difference),
                key: const ValueKey('audit-difference'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: matched ? colors.income : colors.expense,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (matched)
              FilledButton.icon(
                key: const ValueKey('audit-save'),
                onPressed: onSave,
                icon: const Icon(Icons.check),
                label: Text(tr('Save this check')),
              )
            else ...[
              if (onAdd != null)
                FilledButton.icon(
                  key: const ValueKey('audit-add'),
                  onPressed: onAdd,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(
                    difference < 0
                        ? tr('Write the missing expense')
                        : tr('Write the missing income'),
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('audit-adjust'),
                onPressed: onAdjust,
                icon: const Icon(Icons.tune),
                label: Text(
                  tr('Adjust to {amount}', {'amount': formatPoisha(counted)}),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'Adjust writes the difference as a correction. It is not '
                  'counted as spending.',
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
