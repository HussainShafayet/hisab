import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/features/transactions/domain/sms_entry.dart';
import 'package:hishab/features/transactions/domain/sms_plan.dart';

/// What is written in the note: what was done, with whom, and the id that
/// tells this message from the next one.
String smsNoteText(SmsEntry sms) {
  final what = switch (sms.kind) {
    SmsKind.cashOut => tr('Cash out'),
    SmsKind.cashIn => tr('Cash in'),
    SmsKind.received => tr('Received'),
    SmsKind.sent => tr('Sent'),
    SmsKind.payment => tr('Payment'),
    SmsKind.recharge => tr('Mobile recharge'),
    SmsKind.bill => tr('Bill'),
    SmsKind.debited => tr('Debited'),
  };
  final withFee =
      sms.fee > 0 &&
          sms.kind != SmsKind.cashOut &&
          sms.kind != SmsKind.cashIn &&
          sms.kind != SmsKind.received
      ? tr('{fee} fee included', {'fee': formatPoisha(sms.fee)})
      : null;
  return [
    what,
    ?sms.counterparty,
    ?withFee,
    if (sms.trxId != null) 'TrxID ${sms.trxId}',
  ].join(' · ');
}

/// Which account the entry of an SMS goes on, and how sure that is.
String smsAccountText(SmsAccountSource source, String name) => switch (source) {
  SmsAccountSource.named ||
  SmsAccountSource.remembered ||
  SmsAccountSource.matched => tr('Account: {name}.', {'name': name}),
  SmsAccountSource.onlyOne => tr(
    'Account: {name}, your only one of this kind. Check it.',
    {'name': name},
  ),
  SmsAccountSource.unknown => tr(
    'The SMS does not say which account. Choose the account below.',
  ),
};
