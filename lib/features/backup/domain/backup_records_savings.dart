part of 'backup_data.dart';

class BackupGoalCategory {
  const BackupGoalCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.createdAt,
  });

  factory BackupGoalCategory.fromJson(Map<String, Object?> json) {
    const where = 'A goal category';
    return BackupGoalCategory(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      icon: _string(json, 'icon', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final String name;
  final String icon;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'createdAt': _iso(createdAt),
  };
}

class BackupGoal {
  const BackupGoal({
    required this.id,
    required this.name,
    required this.target,
    required this.targetDate,
    required this.icon,
    required this.createdAt,
    this.categoryId,
    this.accountId,
  });

  factory BackupGoal.fromJson(Map<String, Object?> json) {
    const where = 'A savings goal';
    return BackupGoal(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      target: _int(json, 'target', where),
      targetDate: _dateOrNull(json, 'targetDate', where),
      icon: _string(json, 'icon', where),
      createdAt: _date(json, 'createdAt', where),
      categoryId: _intOrNull(json, 'categoryId', where),
      accountId: _intOrNull(json, 'accountId', where),
    );
  }

  final int id;
  final String name;

  /// In poisha.
  final int target;
  final DateTime? targetDate;
  final String icon;
  final DateTime createdAt;
  final int? categoryId;

  /// The account the goal's money was last put in.
  final int? accountId;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'target': target,
    'targetDate': targetDate == null ? null : _iso(targetDate!),
    'icon': icon,
    'createdAt': _iso(createdAt),
    'categoryId': categoryId,
    'accountId': accountId,
  };
}

class BackupGoalEntry {
  const BackupGoalEntry({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.date,
    required this.note,
    required this.createdAt,
    this.transactionId,
  });

  factory BackupGoalEntry.fromJson(Map<String, Object?> json) {
    const where = 'A savings goal entry';
    return BackupGoalEntry(
      id: _int(json, 'id', where),
      goalId: _int(json, 'goalId', where),
      amount: _int(json, 'amount', where),
      date: _date(json, 'date', where),
      note: _string(json, 'note', where),
      createdAt: _date(json, 'createdAt', where),
      transactionId: _intOrNull(json, 'transactionId', where),
    );
  }

  final int id;
  final int goalId;

  /// In poisha; below zero for money taken out.
  final int amount;
  final DateTime date;
  final String note;
  final DateTime createdAt;

  /// The transfer that moved this money, if it moved.
  final int? transactionId;

  Map<String, Object?> toJson() => {
    'id': id,
    'goalId': goalId,
    'amount': amount,
    'date': _iso(date),
    'note': note,
    'createdAt': _iso(createdAt),
    'transactionId': transactionId,
  };
}

class BackupInvestment {
  const BackupInvestment({
    required this.id,
    required this.name,
    required this.note,
    required this.startedOn,
    required this.currentValue,
    required this.isClosed,
    required this.createdAt,
  });

  factory BackupInvestment.fromJson(Map<String, Object?> json) {
    const where = 'An investment';
    final closed = json['isClosed'];
    if (closed is! bool) _damaged('$where has no "isClosed" yes or no.');
    return BackupInvestment(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      note: _string(json, 'note', where),
      startedOn: _date(json, 'startedOn', where),
      currentValue: _intOrNull(json, 'currentValue', where),
      isClosed: closed,
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final String name;
  final String note;
  final DateTime startedOn;

  /// In poisha, or null when it was never set.
  final int? currentValue;
  final bool isClosed;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'note': note,
    'startedOn': _iso(startedOn),
    'currentValue': currentValue,
    'isClosed': isClosed,
    'createdAt': _iso(createdAt),
  };
}

class BackupInvestmentEntry {
  const BackupInvestmentEntry({
    required this.id,
    required this.investmentId,
    required this.kind,
    required this.amount,
    required this.date,
    required this.note,
    required this.accountId,
    required this.transactionId,
    required this.createdAt,
    this.sourceEntryId,
    this.heldTransactionId,
  });

  factory BackupInvestmentEntry.fromJson(Map<String, Object?> json) {
    const where = 'An investment line';
    return BackupInvestmentEntry(
      id: _int(json, 'id', where),
      investmentId: _int(json, 'investmentId', where),
      kind: _string(json, 'kind', where),
      amount: _int(json, 'amount', where),
      date: _date(json, 'date', where),
      note: _string(json, 'note', where),
      accountId: _intOrNull(json, 'accountId', where),
      transactionId: _intOrNull(json, 'transactionId', where),
      createdAt: _date(json, 'createdAt', where),
      sourceEntryId: _intOrNull(json, 'sourceEntryId', where),
      heldTransactionId: _intOrNull(json, 'heldTransactionId', where),
    );
  }

  final int id;
  final int investmentId;

  /// The name of an `InvestmentEntryKind`.
  final String kind;

  /// In poisha, above zero.
  final int amount;
  final DateTime date;
  final String note;
  final int? accountId;
  final int? transactionId;
  final DateTime createdAt;

  /// Of a profit share: the profit line it came out of.
  final int? sourceEntryId;

  /// Of a profit share: the correction holding that part of the profit.
  final int? heldTransactionId;

  Map<String, Object?> toJson() => {
    'id': id,
    'investmentId': investmentId,
    'kind': kind,
    'amount': amount,
    'date': _iso(date),
    'note': note,
    'accountId': accountId,
    'transactionId': transactionId,
    'createdAt': _iso(createdAt),
    'sourceEntryId': sourceEntryId,
    'heldTransactionId': heldTransactionId,
  };
}

class BackupChallenge {
  const BackupChallenge({
    required this.id,
    required this.title,
    required this.kind,
    required this.categoryId,
    required this.limit,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    this.repeats = false,
  });

  factory BackupChallenge.fromJson(Map<String, Object?> json) {
    const where = 'A challenge';
    return BackupChallenge(
      id: _int(json, 'id', where),
      title: _string(json, 'title', where),
      kind: _string(json, 'kind', where),
      categoryId: _intOrNull(json, 'categoryId', where),
      limit: _int(json, 'limit', where),
      startDate: _date(json, 'startDate', where),
      endDate: _date(json, 'endDate', where),
      createdAt: _date(json, 'createdAt', where),
      repeats: json['repeats'] == true,
    );
  }

  final int id;
  final String title;

  /// The name of a [ChallengeKind].
  final String kind;
  final int? categoryId;

  /// In poisha.
  final int limit;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;

  /// Starts again when it is over.
  final bool repeats;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'kind': kind,
    'repeats': repeats,
    'categoryId': categoryId,
    'limit': limit,
    'startDate': _iso(startDate),
    'endDate': _iso(endDate),
    'createdAt': _iso(createdAt),
  };
}
