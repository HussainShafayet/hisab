import 'dart:convert';

import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// One time the money in an account was counted and compared with what is
/// written. Amounts are in poisha.
class BalanceAudit {
  const BalanceAudit({
    required this.at,
    required this.counted,
    required this.expected,
    this.adjusted = false,
  });

  final DateTime at;

  /// What was really there.
  final int counted;

  /// What the app said then.
  final int expected;

  /// The difference was written as a correction.
  final bool adjusted;

  int get difference => counted - expected;
  bool get matched => difference == 0;

  Map<String, Object> toJson() => {
    'at': at.toIso8601String(),
    'counted': counted,
    'expected': expected,
    'adjusted': adjusted,
  };

  /// Null for anything that is not a saved check.
  static BalanceAudit? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final at = json['at'];
    final counted = json['counted'];
    final expected = json['expected'];
    final when = at is String ? DateTime.tryParse(at) : null;
    if (when == null || counted is! int || expected is! int) return null;
    return BalanceAudit(
      at: when,
      counted: counted,
      expected: expected,
      adjusted: json['adjusted'] == true,
    );
  }
}

/// How many checks of one account are kept.
const maxAuditsKept = 20;

/// The name the checks of an account are saved under in the app settings.
String balanceAuditKey(int accountId) => '$balanceAuditPrefix$accountId';

/// What every such name starts with.
const balanceAuditPrefix = 'balance_audit_';

/// The saved checks, newest first. Damaged text reads as none.
List<BalanceAudit> parseAudits(String? saved) {
  if (saved == null) return const [];
  Object? json;
  try {
    json = jsonDecode(saved);
  } on FormatException {
    return const [];
  }
  if (json is! List<Object?>) return const [];
  return [for (final entry in json) ?BalanceAudit.fromJson(entry)]
    ..sort((a, b) => b.at.compareTo(a.at));
}

/// [audits] (newest first) as saved text, the oldest dropped.
String encodeAudits(Iterable<BalanceAudit> audits) => jsonEncode([
  for (final audit in audits.take(maxAuditsKept)) audit.toJson(),
]);

/// The notes and coins in use, in taka.
const takaNotes = [1000, 500, 200, 100, 50, 20, 10, 5, 2, 1];

/// What [counts] (how many of each note) come to, in poisha.
int notesTotal(Map<int, int> counts) =>
    counts.entries.fold(0, (sum, entry) => sum + entry.key * entry.value * 100);

/// How many days back to look when an account was never checked.
const firstAuditDays = 30;

/// From which day the entries could explain a difference: the day of the last
/// check, or 30 days back.
DateTime auditSince(List<BalanceAudit> audits, DateTime now) {
  if (audits.isNotEmpty) return dateOnly(audits.first.at);
  return DateTime(now.year, now.month, now.day - firstAuditDays);
}

/// Dated, or typed in, on [since] or later.
bool _isRecent(TransactionItem item, DateTime since) =>
    !item.date.toLocal().isBefore(since) ||
    !item.createdAt.toLocal().isBefore(since);

bool _touches(TransactionItem item, int accountId) =>
    item.accountId == accountId || item.toAccountId == accountId;

/// The entries of [accountId] since [since], newest first.
List<TransactionItem> auditEntries(
  Iterable<TransactionItem> items, {
  required int accountId,
  required DateTime since,
}) =>
    [
      for (final item in items)
        if (_touches(item, accountId) && _isRecent(item, since)) item,
    ]..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      // The same moment: the one written later first.
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });

/// Why an entry is worth a second look.
enum AuditClueKind {
  /// The same entry a second time on the same day.
  twice,

  /// On this account, for exactly the difference.
  sameAmount,

  /// On another account, for exactly the difference: maybe the money moved
  /// here instead.
  otherWallet,

  /// Dated after today, and counted in the balance already.
  future,
}

typedef AuditClue = ({AuditClueKind kind, TransactionItem item});

/// The entries that could explain why [accountId] holds [difference] more (or,
/// below zero, less) than written. Each entry once, with the first reason.
List<AuditClue> auditClues(
  Iterable<TransactionItem> items, {
  required int accountId,
  required int difference,
  required DateTime since,
  required DateTime now,
}) {
  if (difference == 0) return const [];
  final amount = difference.abs();
  final mine = auditEntries(items, accountId: accountId, since: since);
  final found = <int, AuditClue>{};
  void add(AuditClueKind kind, TransactionItem item) =>
      found.putIfAbsent(item.id, () => (kind: kind, item: item));

  final seen = <String>{};
  // Oldest first, so the later copy is the one pointed at.
  for (final item in mine.reversed) {
    if (item.isAdjustment) continue;
    final day = dateOnly(item.date.toLocal());
    final key =
        '$day|${item.type.name}|${item.amount}|${item.accountId}|'
        '${item.toAccountId}';
    if (!seen.add(key)) add(AuditClueKind.twice, item);
  }
  for (final item in mine) {
    if (!item.isAdjustment && item.amount == amount) {
      add(AuditClueKind.sameAmount, item);
    }
  }
  // Money missing here may have been spent from here but written elsewhere.
  final wanted = difference < 0
      ? TransactionType.expense
      : TransactionType.income;
  for (final item in items) {
    if (!_touches(item, accountId) &&
        !item.isAdjustment &&
        item.type == wanted &&
        item.amount == amount &&
        _isRecent(item, since)) {
      add(AuditClueKind.otherWallet, item);
    }
  }
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  for (final item in mine) {
    if (!item.date.toLocal().isBefore(tomorrow)) {
      add(AuditClueKind.future, item);
    }
  }
  return found.values.toList();
}
