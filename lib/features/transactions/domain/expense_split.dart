import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';

/// One part of an expense that is split over categories. [amount] is in
/// poisha.
typedef SplitPart = ({int categoryId, int amount});

int splitTotal(Iterable<SplitPart> parts) =>
    parts.fold(0, (sum, part) => sum + part.amount);

/// The expenses to save for [whole] split into [parts]: each is [whole] with
/// its own category and amount. The parts have to add up to the whole. Its
/// dollars are shared in the same proportion, to the cent.
List<TransactionInput> splitInputs(
  TransactionInput whole,
  List<SplitPart> parts,
) {
  if (parts.length < 2) {
    throw ValidationException(tr('A split needs at least two parts.'));
  }
  if (parts.any((part) => part.amount <= 0)) {
    throw ValidationException(tr('Every part needs an amount.'));
  }
  if (splitTotal(parts) != whole.amount) {
    throw ValidationException(tr('The parts do not add up to the amount.'));
  }
  final usd = whole.usdAmount;
  var takaSoFar = 0;
  var usdSoFar = 0;
  return [
    for (final (index, part) in parts.indexed)
      () {
        int? partUsd;
        if (usd != null) {
          // Sharing the running total keeps the sum exact.
          takaSoFar += part.amount;
          final upTo = (usd * takaSoFar / whole.amount).round();
          partUsd = upTo - usdSoFar;
          usdSoFar = upTo;
        }
        return TransactionInput(
          type: whole.type,
          amount: part.amount,
          accountId: whole.accountId,
          categoryId: part.categoryId,
          date: whole.date,
          note: whole.note,
          usdAmount: partUsd == 0 ? null : partUsd,
          tagId: whole.tagId,
          feeling: whole.feeling,
          // The photo goes with the first part.
          receipt: index == 0 ? whole.receipt : null,
        );
      }(),
  ];
}
