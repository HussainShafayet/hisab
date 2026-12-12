import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalance,
    required this.includeInTotal,
    required this.isArchived,
    this.creditLimit,
    this.usdLimit,
    this.usdReset,
    this.usdCycleStart,
    this.usdUsedBefore,
    this.billDueDay,
  });

  final int id;
  final String name;
  final AccountType type;

  /// In poisha. May be negative.
  final int openingBalance;

  /// Whether this account counts towards the total balance.
  final bool includeInTotal;

  /// Archived accounts are hidden from lists but keep their transactions.
  final bool isArchived;

  /// A credit card's limit in poisha, when one was set.
  final int? creditLimit;

  /// The dollar limit of a debit or credit card, in US cents, if any: the part
  /// of a credit card's limit held in dollars (and [creditLimit] the taka
  /// part), or the dollars the bank endorsed, by [dollarReset].
  final int? usdLimit;

  /// How the dollar limit starts again, as saved. Null for a card saved
  /// before allowances: see [dollarReset].
  final DollarReset? usdReset;

  /// The day an allowance was endorsed, for one that starts again every month
  /// or year.
  final DateTime? usdCycleStart;

  /// Dollars used before the card was added, in US cents.
  final int? usdUsedBefore;

  /// The day of the month a credit card's bill is due (1 to 31), if set.
  final int? billDueDay;

  bool get isCreditCard => type == AccountType.creditCard;

  /// A debit card: the old "Card" kind.
  bool get isDebitCard => type == AccountType.card;

  /// A card, debit or credit: the kinds that can have a dollar limit.
  bool get isCard => isDebitCard || isCreditCard;

  /// How the dollar limit starts again, or null without a dollar limit. A
  /// credit card saved before allowances had one only as a credit line.
  DollarReset? get dollarReset => usdLimit == null
      ? null
      : usdReset ?? (isCreditCard ? DollarReset.bill : DollarReset.never);

  /// The dollar limit is an allowance (it starts again by a period, or never)
  /// and not a credit line that bill payments clear.
  bool get hasDollarAllowance =>
      usdLimit != null && dollarReset != DollarReset.bill;
}

/// An [Account] together with its current balance in poisha.
class AccountWithBalance {
  const AccountWithBalance({required this.account, required this.balance});

  final Account account;
  final int balance;
}
