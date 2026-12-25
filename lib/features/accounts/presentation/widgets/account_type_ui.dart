import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';

extension AccountTypeUi on AccountType {
  String get label => switch (this) {
    AccountType.cash => tr('Cash'),
    AccountType.mobileBanking => tr('Mobile banking'),
    AccountType.bank => tr('Bank'),
    AccountType.card => tr('Debit card'),
    AccountType.creditCard => tr('Credit card'),
  };

  /// The color of the account's card. Dark enough for white text on it.
  Color get color => switch (this) {
    AccountType.cash => Palette.cash,
    AccountType.mobileBanking => Palette.mobileBanking,
    AccountType.bank => Palette.bank,
    AccountType.card => Palette.debitCard,
    AccountType.creditCard => Palette.creditCard,
  };

  IconData get icon => switch (this) {
    AccountType.cash => Icons.payments_outlined,
    AccountType.mobileBanking => Icons.smartphone,
    AccountType.bank => Icons.account_balance_outlined,
    AccountType.card => Icons.payment,
    AccountType.creditCard => Icons.credit_card,
  };
}
