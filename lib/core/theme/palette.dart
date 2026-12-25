import 'package:flutter/painting.dart';

/// Every fixed color of the app: those that do not follow the light or dark
/// theme. Colors that do are in the `ColorScheme` and `FinanceColors`.
abstract final class Palette {
  /// The brand teal, the seed of both themes.
  static const teal = Color(0xFF00796B);

  /// The ground of the top cards in the dark theme.
  static const deepTeal = Color(0xFF00695C);

  /// The coin's gold: the + button, and marks on the top cards.
  static const gold = Color(0xFFFFD166);
  static const onGold = Color(0xFF1D2A00);

  // On the teal of the top cards, the same in both themes.
  static const heroSoft = Color(0xCCFFFFFF);
  static const heroTile = Color(0x1FFFFFFF);
  static const heroTrack = Color(0x33FFFFFF);
  static const heroLine = Color(0x55FFFFFF);
  static const heroIncome = Color(0xFFC8F5CE);
  static const heroExpense = Color(0xFFFFD0CB);
  static const heroLow = Color(0xFFFFE082);
  static const heroWarning = Color(0xFFFFB74D);
  static const heroOver = Color(0xFFFF9E94);
  static const heroMint = Color(0xFF8FE8D8);

  // Light pills and buttons on a top card, and the text in them.
  static const pill = Color(0xFFFFE7B0);
  static const onPill = Color(0xFF3A2A00);
  static const onPillGood = Color(0xFF0B3D14);

  // A card that asks for something still to do.
  static const noteLight = Color(0xFFFFF4D6);
  static const noteDark = Color(0xFF3A2E14);

  // Kinds of account.
  static const cash = Color(0xFF2E7D32);
  static const mobileBanking = Color(0xFFA0206F);
  static const bank = Color(0xFF1565C0);
  static const debitCard = Color(0xFF5E35B1);
  static const creditCard = Color(0xFFD84315);

  static const goldMetal = Color(0xFFD4A017);
  static const silverMetal = Color(0xFF90A4AE);

  // Badges.
  static const badgeOrange = Color(0xFFD84E0B);
  static const badgeBlue = Color(0xFF1976D2);
  static const badgeGreen = Color(0xFF388E3C);
  static const badgePurple = Color(0xFF8E24AA);
  static const badgeGold = Color(0xFFB26A00);
  static const badgeRed = Color(0xFFC62828);
  static const badgeSlate = Color(0xFF546E7A);

  /// The people of loans, one for each name. White stands clear on all of them,
  /// and none is the green or red that says which way money goes.
  static const people = <Color>[
    Color(0xFF1565C0),
    Color(0xFF5E35B1),
    Color(0xFF8E24AA),
    Color(0xFFA0206F),
    Color(0xFF00728A),
    Color(0xFF9A5B00),
    Color(0xFF6D4C41),
    Color(0xFF455A64),
  ];

  /// Ink on the white paper of a report made into a PDF.
  static const printInk = Color(0xFF1B2420);
  static const printSoft = Color(0xFF5B6661);
  static const printLine = Color(0xFFD9DEDB);
}
