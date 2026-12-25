part of 'backup_data.dart';

class BackupDebt {
  const BackupDebt({
    required this.id,
    required this.person,
    required this.direction,
    required this.amount,
    required this.openedOn,
    required this.dueOn,
    required this.note,
    required this.accountId,
    required this.transactionId,
    required this.createdAt,
  });

  factory BackupDebt.fromJson(Map<String, Object?> json) {
    const where = 'A loan';
    return BackupDebt(
      id: _int(json, 'id', where),
      person: _string(json, 'person', where),
      direction: _enum(DebtDirection.values, json, 'direction', where),
      amount: _int(json, 'amount', where),
      openedOn: _date(json, 'openedOn', where),
      dueOn: _dateOrNull(json, 'dueOn', where),
      note: _string(json, 'note', where),
      accountId: _intOrNull(json, 'accountId', where),
      transactionId: _intOrNull(json, 'transactionId', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final String person;
  final DebtDirection direction;
  final int amount;
  final DateTime openedOn;
  final DateTime? dueOn;
  final String note;
  final int? accountId;
  final int? transactionId;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'person': person,
    'direction': direction.name,
    'amount': amount,
    'openedOn': _iso(openedOn),
    'dueOn': dueOn == null ? null : _iso(dueOn!),
    'note': note,
    'accountId': accountId,
    'transactionId': transactionId,
    'createdAt': _iso(createdAt),
  };
}

class BackupDebtPayment {
  const BackupDebtPayment({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.paidOn,
    required this.note,
    required this.accountId,
    required this.transactionId,
    required this.createdAt,
    this.feeTransactionId,
  });

  factory BackupDebtPayment.fromJson(Map<String, Object?> json) {
    const where = 'A loan payment';
    return BackupDebtPayment(
      id: _int(json, 'id', where),
      debtId: _int(json, 'debtId', where),
      amount: _int(json, 'amount', where),
      paidOn: _date(json, 'paidOn', where),
      note: _string(json, 'note', where),
      accountId: _intOrNull(json, 'accountId', where),
      transactionId: _intOrNull(json, 'transactionId', where),
      createdAt: _date(json, 'createdAt', where),
      feeTransactionId: _intOrNull(json, 'feeTransactionId', where),
    );
  }

  final int id;
  final int debtId;
  final int amount;
  final DateTime paidOn;
  final String note;
  final int? accountId;
  final int? transactionId;
  final DateTime createdAt;

  /// The expense of a transfer charge paid with it (not checked: the entry
  /// may have been deleted by hand).
  final int? feeTransactionId;

  Map<String, Object?> toJson() => {
    'id': id,
    'debtId': debtId,
    'amount': amount,
    'paidOn': _iso(paidOn),
    'note': note,
    'accountId': accountId,
    'transactionId': transactionId,
    'createdAt': _iso(createdAt),
    'feeTransactionId': feeTransactionId,
  };
}

class BackupDebtCharge {
  const BackupDebtCharge({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.chargedOn,
    required this.kind,
    required this.note,
    required this.transactionId,
    required this.expenseId,
    required this.createdAt,
  });

  factory BackupDebtCharge.fromJson(Map<String, Object?> json) {
    const where = 'A loan charge';
    return BackupDebtCharge(
      id: _int(json, 'id', where),
      debtId: _int(json, 'debtId', where),
      amount: _int(json, 'amount', where),
      chargedOn: _date(json, 'chargedOn', where),
      kind: _enum(DebtChargeKind.values, json, 'kind', where),
      note: _string(json, 'note', where),
      transactionId: _intOrNull(json, 'transactionId', where),
      expenseId: _intOrNull(json, 'expenseId', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final int debtId;
  final int amount;
  final DateTime chargedOn;
  final DebtChargeKind kind;
  final String note;
  final int? transactionId;
  final int? expenseId;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'debtId': debtId,
    'amount': amount,
    'chargedOn': _iso(chargedOn),
    'kind': kind.name,
    'note': note,
    'transactionId': transactionId,
    'expenseId': expenseId,
    'createdAt': _iso(createdAt),
  };
}
