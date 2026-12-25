import 'dart:convert';

import 'package:hishab/features/transactions/domain/expense_split.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// What was on the entry form when the camera was opened. Android may close the
/// app to make room for the camera; with this the form comes back as it was.
class FormDraft {
  const FormDraft({
    required this.savedAt,
    required this.type,
    required this.day,
    this.editId,
    this.amount = '',
    this.note = '',
    this.fee = '',
    this.usd = '',
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.tagId,
    this.feeling,
    this.minutes,
    this.split,
    this.smsSource,
    this.smsWalletIsTo = false,
    this.receiptTakenOff = false,
  });

  final DateTime savedAt;

  /// The entry that was being changed, or null for a new one.
  final int? editId;
  final TransactionType type;

  /// The fields as they were typed.
  final String amount;
  final String note;
  final String fee;
  final String usd;
  final int? accountId;
  final int? toAccountId;
  final int? categoryId;
  final int? tagId;
  final Feeling? feeling;
  final DateTime day;

  /// The time chosen by hand, in minutes after midnight.
  final int? minutes;
  final List<SplitPart>? split;
  final String? smsSource;
  final bool smsWalletIsTo;

  /// The photo the entry had was taken off before a new one was asked for.
  final bool receiptTakenOff;

  /// A draft is for the moment after the camera, not for next week.
  bool isFresh(DateTime now) {
    final age = now.difference(savedAt);
    return !age.isNegative && age < const Duration(days: 1);
  }

  String encode() => jsonEncode({
    'savedAt': savedAt.toIso8601String(),
    'editId': editId,
    'type': type.name,
    'amount': amount,
    'note': note,
    'fee': fee,
    'usd': usd,
    'accountId': accountId,
    'toAccountId': toAccountId,
    'categoryId': categoryId,
    'tagId': tagId,
    'feeling': feeling?.name,
    'day': day.toIso8601String(),
    'minutes': minutes,
    'split': split == null
        ? null
        : [
            for (final part in split!) [part.categoryId, part.amount],
          ],
    'smsSource': smsSource,
    'smsWalletIsTo': smsWalletIsTo,
    'receiptTakenOff': receiptTakenOff,
  });

  /// Null when [text] is not a draft this version can read.
  static FormDraft? decode(String text) {
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      final split = map['split'] as List<Object?>?;
      return FormDraft(
        savedAt: DateTime.parse(map['savedAt']! as String),
        editId: map['editId'] as int?,
        type: TransactionType.values.byName(map['type']! as String),
        amount: map['amount']! as String,
        note: map['note']! as String,
        fee: map['fee']! as String,
        usd: map['usd']! as String,
        accountId: map['accountId'] as int?,
        toAccountId: map['toAccountId'] as int?,
        categoryId: map['categoryId'] as int?,
        tagId: map['tagId'] as int?,
        feeling: Feeling.values.asNameMap()[map['feeling']],
        day: DateTime.parse(map['day']! as String),
        minutes: map['minutes'] as int?,
        split: split == null
            ? null
            : [
                for (final part in split.cast<List<Object?>>())
                  (categoryId: part[0]! as int, amount: part[1]! as int),
              ],
        smsSource: map['smsSource'] as String?,
        smsWalletIsTo: map['smsWalletIsTo']! as bool,
        receiptTakenOff: map['receiptTakenOff']! as bool,
      );
    } on Object {
      return null;
    }
  }
}
