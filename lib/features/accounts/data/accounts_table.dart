import 'package:drift/drift.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';

/// Rows are never deleted, only archived (see [isArchived]), so old
/// transactions always keep a valid account.
@DataClassName('AccountRow')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 60)();

  TextColumn get type => textEnum<AccountType>()();

  /// In poisha (1 BDT = 100 poisha). May be negative, e.g. a credit card.
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();

  /// A credit card only: the most it may owe, in poisha. Null when not set.
  IntColumn get creditLimit => integer().nullable()();

  /// A debit or credit card: the dollars the card may be spent in, in US
  /// cents. For a credit card that starts again [DollarReset.bill] it is the
  /// part of the limit held in dollars, and [creditLimit] is the taka part;
  /// for an allowance it is what the bank endorsed. Null when the card has no
  /// dollar limit.
  IntColumn get usdLimit => integer().nullable()();

  /// How the dollar limit starts again. Null on a card saved before
  /// allowances: a credit card with a dollar limit then means
  /// [DollarReset.bill].
  TextColumn get usdReset => textEnum<DollarReset>().nullable()();

  /// The day an allowance was endorsed (monthly and yearly ones): periods
  /// count from it. Null otherwise.
  DateTimeColumn get usdCycleStart => dateTime().nullable()();

  /// Dollars used before the card was added, in US cents, counted in the first
  /// period (always, for an allowance that never starts again). Null if none.
  IntColumn get usdUsedBefore => integer().nullable()();

  /// The dollars the bank said were due when the card was last matched with
  /// it, in US cents, and when. Entries dated up to then are part of that
  /// figure; later ones are added to it. Null when never matched.
  IntColumn get usdMatchedDue => integer().nullable()();
  DateTimeColumn get usdMatchedAt => dateTime().nullable()();

  /// A credit card only: the day of the month the bill is due, 1 to 31. In a
  /// shorter month it is the last day. Null when not set.
  IntColumn get billDueDay => integer().nullable()();

  BoolColumn get includeInTotal =>
      boolean().withDefault(const Constant(true))();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
