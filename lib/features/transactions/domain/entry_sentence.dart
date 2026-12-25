import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// A whole entry in one plain sentence, to read before saving. [parts] is how
/// many categories an expense is split over, or null when it is not.
String entrySentence({
  required TransactionType type,
  required int amount,
  required String account,
  required String toAccount,
  required String category,
  int? parts,
}) {
  final args = {'amount': formatPoisha(amount), 'account': account};
  return switch (type) {
    TransactionType.transfer => tr('{amount} from {account} to {to}', {
      ...args,
      'to': toAccount,
    }),
    TransactionType.expense when parts != null => tr(
      '{amount} from {account}, in {n} parts',
      {...args, 'n': parts},
    ),
    TransactionType.income => tr('{amount} into {account}, from {category}', {
      ...args,
      'category': category,
    }),
    TransactionType.expense => tr('{amount} from {account}, for {category}', {
      ...args,
      'category': category,
    }),
  };
}
