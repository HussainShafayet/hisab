import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/accounts/domain/balance_audit.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

final _now = DateTime(2026, 10, 20, 12);
final _since = DateTime(2026, 10, 10);

TransactionItem _tx(
  int id,
  int amount, {
  int account = 1,
  TransactionType type = TransactionType.expense,
  DateTime? date,
  DateTime? created,
  bool adjustment = false,
}) => TransactionItem(
  id: id,
  type: type,
  amount: amount,
  accountId: account,
  accountName: 'Account $account',
  date: date ?? DateTime(2026, 10, 15),
  note: '',
  createdAt: created ?? date ?? DateTime(2026, 10, 15),
  isAdjustment: adjustment,
);

List<AuditClue> _clues(List<TransactionItem> items, int difference) =>
    auditClues(
      items,
      accountId: 1,
      difference: difference,
      since: _since,
      now: _now,
    );

void main() {
  test('saved checks read back newest first, and damage reads as none', () {
    final older = BalanceAudit(
      at: DateTime(2026, 10, 1),
      counted: 100,
      expected: 100,
    );
    final newer = BalanceAudit(
      at: DateTime(2026, 10, 5),
      counted: 90,
      expected: 100,
      adjusted: true,
    );

    final read = parseAudits(encodeAudits([older, newer]));

    expect(read.map((a) => a.counted), [90, 100]);
    expect(read.first.adjusted, isTrue);
    expect(read.first.difference, -10);
    expect(parseAudits('not json'), isEmpty);
    expect(parseAudits('[{"at":"x"}, 5]'), isEmpty);
    expect(parseAudits(null), isEmpty);
  });

  test('only the newest checks are kept', () {
    final many = [
      for (var i = 0; i < 30; i++)
        BalanceAudit(at: DateTime(2026, 10, 1), counted: i, expected: i),
    ];

    expect(parseAudits(encodeAudits(many)), hasLength(maxAuditsKept));
  });

  test('notes add up', () {
    // 2 x 100 + 4 x 10 + 6 x 1 = 246 taka.
    expect(notesTotal({100: 2, 10: 4, 1: 6}), 24600);
    expect(notesTotal({}), 0);
  });

  test('looks back to the last check, or 30 days', () {
    expect(auditSince([], _now), DateTime(2026, 9, 20));
    expect(
      auditSince([
        BalanceAudit(at: DateTime(2026, 10, 12, 18), counted: 0, expected: 0),
      ], _now),
      DateTime(2026, 10, 12),
    );
  });

  test('lists this account, also an old date typed in lately', () {
    final items = [
      _tx(1, 100),
      _tx(2, 100, account: 2),
      _tx(3, 100, date: DateTime(2026, 9), created: DateTime(2026, 10, 16)),
      _tx(4, 100, date: DateTime(2026, 9)),
    ];

    final ids = auditEntries(
      items,
      accountId: 1,
      since: _since,
    ).map((e) => e.id);

    expect(ids, [1, 3]);
  });

  group('clues', () {
    test('none when it matches', () {
      expect(_clues([_tx(1, 100)], 0), isEmpty);
    });

    test('an entry written twice, and one the size of the difference', () {
      final found = _clues([_tx(1, 500), _tx(2, 500), _tx(3, 300)], -300);

      expect(
        {for (final c in found) c.item.id: c.kind},
        {2: AuditClueKind.twice, 3: AuditClueKind.sameAmount},
      );
    });

    test('money missing may be an expense written on another account', () {
      final items = [
        _tx(1, 300, account: 2),
        _tx(2, 300, account: 2, type: TransactionType.income),
      ];

      expect(_clues(items, -300).single.item.id, 1);
      expect(_clues(items, 300).single.item.id, 2);
      expect(_clues(items, -300).single.kind, AuditClueKind.otherWallet);
    });

    test('an entry dated after today, and never a correction', () {
      final found = _clues([
        _tx(1, 100, date: DateTime(2026, 10, 25)),
        _tx(2, 300, adjustment: true),
      ], -300);

      expect(found.single.kind, AuditClueKind.future);
    });
  });
}
