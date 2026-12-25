import 'package:flutter/widgets.dart';

/// The four corner sizes of the app. Nothing else rounds its corners by hand;
/// see test/core/theme/tokens_test.dart.
abstract final class Corners {
  /// Thin bars and legend marks.
  static const tinyRadius = Radius.circular(4);

  /// Fields, chips and tiles inside a card.
  static const smallRadius = Radius.circular(12);

  /// Cards.
  static const cardRadius = Radius.circular(20);

  /// The big card at the top of a page, dialogs and sheets.
  static const heroRadius = Radius.circular(28);

  static const tiny = BorderRadius.all(tinyRadius);
  static const small = BorderRadius.all(smallRadius);
  static const card = BorderRadius.all(cardRadius);
  static const hero = BorderRadius.all(heroRadius);
}

/// How long things take to move.
abstract final class Motion {
  /// An answer to a finger: a press, a button that hides.
  static const quick = Duration(milliseconds: 150);

  /// One thing turns into another: tabs, a panel that opens.
  static const normal = Duration(milliseconds: 250);

  /// A number, bar or chart grows to its value.
  static const grow = Duration(milliseconds: 700);

  /// A drawing appears.
  static const scene = Duration(milliseconds: 1100);
}

/// The gaps between things, in dp.
const gapScale = <double>[2, 4, 8, 12, 16, 20, 24];
