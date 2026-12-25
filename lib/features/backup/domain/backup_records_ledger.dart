part of 'backup_data.dart';

class BackupAccount {
  const BackupAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalance,
    required this.includeInTotal,
    required this.isArchived,
    required this.createdAt,
    this.creditLimit,
    this.usdLimit,
    this.usdReset,
    this.usdCycleStart,
    this.usdUsedBefore,
    this.usdMatchedDue,
    this.usdMatchedAt,
    this.billDueDay,
  });

  factory BackupAccount.fromJson(Map<String, Object?> json) {
    const where = 'An account';
    return BackupAccount(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      type: _enum(AccountType.values, json, 'type', where),
      openingBalance: _int(json, 'openingBalance', where),
      includeInTotal: _bool(json, 'includeInTotal', where),
      isArchived: _bool(json, 'isArchived', where),
      createdAt: _date(json, 'createdAt', where),
      creditLimit: _intOrNull(json, 'creditLimit', where),
      usdLimit: _intOrNull(json, 'usdLimit', where),
      usdReset: DollarReset.fromName(
        json['usdReset'] is String ? json['usdReset'] as String : null,
      ),
      usdCycleStart: _dateOrNull(json, 'usdCycleStart', where),
      usdUsedBefore: _intOrNull(json, 'usdUsedBefore', where),
      usdMatchedDue: _intOrNull(json, 'usdMatchedDue', where),
      usdMatchedAt: _dateOrNull(json, 'usdMatchedAt', where),
      billDueDay: _intOrNull(json, 'billDueDay', where),
    );
  }

  final int id;
  final String name;
  final AccountType type;
  final int openingBalance;
  final bool includeInTotal;
  final bool isArchived;
  final DateTime createdAt;

  /// Credit cards only (format 4 and later).
  final int? creditLimit;

  /// In US cents (format 5 and later).
  final int? usdLimit;

  /// The dollar allowance (format 18 and later).
  final DollarReset? usdReset;
  final DateTime? usdCycleStart;
  final int? usdUsedBefore;

  /// The dollars matched with the bank (format 19 and later).
  final int? usdMatchedDue;
  final DateTime? usdMatchedAt;
  final int? billDueDay;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'openingBalance': openingBalance,
    'includeInTotal': includeInTotal,
    'isArchived': isArchived,
    'createdAt': _iso(createdAt),
    'creditLimit': creditLimit,
    'usdLimit': usdLimit,
    'usdReset': usdReset?.name,
    'usdCycleStart': usdCycleStart == null ? null : _iso(usdCycleStart!),
    'usdUsedBefore': usdUsedBefore,
    'usdMatchedDue': usdMatchedDue,
    'usdMatchedAt': usdMatchedAt == null ? null : _iso(usdMatchedAt!),
    'billDueDay': billDueDay,
  };
}

class BackupCategory {
  const BackupCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.parentId,
    required this.icon,
    required this.color,
    required this.isArchived,
    required this.sortOrder,
  });

  factory BackupCategory.fromJson(Map<String, Object?> json) {
    const where = 'A category';
    return BackupCategory(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      type: _enum(CategoryType.values, json, 'type', where),
      parentId: _intOrNull(json, 'parentId', where),
      icon: _string(json, 'icon', where),
      color: _int(json, 'color', where),
      isArchived: _bool(json, 'isArchived', where),
      sortOrder: _int(json, 'sortOrder', where),
    );
  }

  final int id;
  final String name;
  final CategoryType type;
  final int? parentId;
  final String icon;
  final int color;
  final bool isArchived;
  final int sortOrder;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'parentId': parentId,
    'icon': icon,
    'color': color,
    'isArchived': isArchived,
    'sortOrder': sortOrder,
  };
}

class BackupCategoryImage {
  const BackupCategoryImage({
    required this.id,
    required this.bytes,
    required this.createdAt,
  });

  factory BackupCategoryImage.fromJson(Map<String, Object?> json) {
    const where = 'A category photo';
    final Uint8List bytes;
    try {
      bytes = base64Decode(_string(json, 'bytes', where));
    } on FormatException {
      _damaged('a category photo cannot be read.');
    }
    return BackupCategoryImage(
      id: _int(json, 'id', where),
      bytes: bytes,
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;

  /// A small PNG.
  final Uint8List bytes;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'bytes': base64Encode(bytes),
    'createdAt': _iso(createdAt),
  };
}

class BackupTransaction {
  const BackupTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.toAccountId,
    required this.categoryId,
    required this.date,
    required this.note,
    required this.isAdjustment,
    required this.createdAt,
    required this.updatedAt,
    this.usdAmount,
    this.tagId,
    this.feeling,
  });

  factory BackupTransaction.fromJson(Map<String, Object?> json) {
    const where = 'A transaction';
    return BackupTransaction(
      id: _int(json, 'id', where),
      type: _enum(TransactionType.values, json, 'type', where),
      amount: _int(json, 'amount', where),
      accountId: _int(json, 'accountId', where),
      toAccountId: _intOrNull(json, 'toAccountId', where),
      categoryId: _intOrNull(json, 'categoryId', where),
      date: _date(json, 'date', where),
      note: _string(json, 'note', where),
      isAdjustment: _bool(json, 'isAdjustment', where, orElse: false),
      usdAmount: _intOrNull(json, 'usdAmount', where),
      tagId: _intOrNull(json, 'tagId', where),
      feeling: json['feeling'] == null
          ? null
          : _enum(Feeling.values, json, 'feeling', where),
      createdAt: _date(json, 'createdAt', where),
      updatedAt: _date(json, 'updatedAt', where),
    );
  }

  final int id;
  final TransactionType type;

  /// In poisha.
  final int amount;
  final int accountId;
  final int? toAccountId;
  final int? categoryId;
  final DateTime date;
  final String note;
  final bool isAdjustment;

  /// In US cents (format 5 and later).
  final int? usdAmount;

  /// A trip or event (format 7 and later).
  final int? tagId;

  /// How an expense felt (format 10 and later).
  final Feeling? feeling;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'accountId': accountId,
    'toAccountId': toAccountId,
    'categoryId': categoryId,
    'date': _iso(date),
    'note': note,
    'isAdjustment': isAdjustment,
    'usdAmount': usdAmount,
    'tagId': tagId,
    'feeling': feeling?.name,
    'createdAt': _iso(createdAt),
    'updatedAt': _iso(updatedAt),
  };
}

class BackupReceiptPhoto {
  const BackupReceiptPhoto({
    required this.transactionId,
    required this.bytes,
    required this.createdAt,
  });

  factory BackupReceiptPhoto.fromJson(Map<String, Object?> json) {
    const where = 'A receipt photo';
    final Uint8List bytes;
    try {
      bytes = base64Decode(_string(json, 'bytes', where));
    } on FormatException {
      _damaged('a receipt photo cannot be read.');
    }
    return BackupReceiptPhoto(
      transactionId: _int(json, 'transactionId', where),
      bytes: bytes,
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int transactionId;

  /// A small JPEG.
  final Uint8List bytes;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'transactionId': transactionId,
    'bytes': base64Encode(bytes),
    'createdAt': _iso(createdAt),
  };
}

class BackupBudget {
  const BackupBudget({
    required this.id,
    required this.month,
    required this.categoryId,
    required this.amount,
    this.noCarry = false,
  });

  factory BackupBudget.fromJson(Map<String, Object?> json) {
    const where = 'A budget';
    return BackupBudget(
      id: _int(json, 'id', where),
      month: _string(json, 'month', where),
      categoryId: _intOrNull(json, 'categoryId', where),
      amount: _int(json, 'amount', where),
      noCarry: json['noCarry'] == true,
    );
  }

  final int id;

  /// `YYYY-MM`.
  final String month;
  final int? categoryId;

  /// In poisha.
  final int amount;

  /// Takes nothing from the months before and passes nothing on.
  final bool noCarry;

  Map<String, Object?> toJson() => {
    'id': id,
    'month': month,
    'categoryId': categoryId,
    'amount': amount,
    'noCarry': noCarry,
  };
}

class BackupTag {
  const BackupTag({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  factory BackupTag.fromJson(Map<String, Object?> json) {
    const where = 'A tag';
    return BackupTag(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final String name;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'createdAt': _iso(createdAt),
  };
}

class BackupRecurringRule {
  const BackupRecurringRule({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.categoryId,
    required this.frequency,
    required this.startDate,
    required this.nextDue,
    required this.endDate,
    required this.autoAdd,
    required this.remind,
    required this.isPaused,
    required this.createdAt,
  });

  factory BackupRecurringRule.fromJson(Map<String, Object?> json) {
    const where = 'A recurring item';
    return BackupRecurringRule(
      id: _int(json, 'id', where),
      title: _string(json, 'title', where),
      type: _enum(TransactionType.values, json, 'type', where),
      amount: _int(json, 'amount', where),
      accountId: _int(json, 'accountId', where),
      categoryId: _int(json, 'categoryId', where),
      frequency: _enum(RecurrenceFrequency.values, json, 'frequency', where),
      startDate: _date(json, 'startDate', where),
      nextDue: _date(json, 'nextDue', where),
      endDate: _dateOrNull(json, 'endDate', where),
      autoAdd: _bool(json, 'autoAdd', where),
      remind: _bool(json, 'remind', where),
      isPaused: _bool(json, 'isPaused', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final String title;
  final TransactionType type;
  final int amount;
  final int accountId;
  final int categoryId;
  final RecurrenceFrequency frequency;
  final DateTime startDate;
  final DateTime nextDue;
  final DateTime? endDate;
  final bool autoAdd;
  final bool remind;
  final bool isPaused;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'type': type.name,
    'amount': amount,
    'accountId': accountId,
    'categoryId': categoryId,
    'frequency': frequency.name,
    'startDate': _iso(startDate),
    'nextDue': _iso(nextDue),
    'endDate': endDate == null ? null : _iso(endDate!),
    'autoAdd': autoAdd,
    'remind': remind,
    'isPaused': isPaused,
    'createdAt': _iso(createdAt),
  };
}
