import 'package:characters/characters.dart';
import 'package:hishab/features/debts/domain/debt.dart';

/// What a loan is with, as far as its name tells.
enum PersonKind { person, bank, card, shop }

const _words = {
  PersonKind.card: {'card', 'cards', 'কার্ড'},
  PersonKind.bank: {'bank', 'ব্যাংক', 'ব্যাঙ্ক'},
  PersonKind.shop: {
    'shop',
    'store',
    'dokan',
    'pharmacy',
    'mart',
    'দোকান',
    'স্টোর',
    'ফার্মেসি',
  },
};

/// A bank, a card or a shop when one of the words of [name] says so (a card
/// of a bank is a card), otherwise a person.
PersonKind personKind(String name) {
  final words = personKey(name).split(RegExp(r'[\s,.()/-]+')).toSet();
  for (final MapEntry(:key, :value) in _words.entries) {
    if (words.any(value.contains)) return key;
  }
  return PersonKind.person;
}

/// The letter for [name]: "K" for karim, "র" for রহিম. A Bangla letter comes
/// without its vowel sign, so it stays clear when it is small.
String personLetter(String name) {
  final clean = name.trim();
  if (clean.isEmpty) return '?';
  final first = clean.runes.first;
  if (first >= 0x0980 && first <= 0x09FF) return String.fromCharCode(first);
  return clean.characters.first.toUpperCase();
}

/// A number from 0 to [count] - 1 that stays the same for one name, on every
/// phone and in every version (a `hashCode` need not).
int personColorIndex(String name, int count) {
  var sum = 7;
  for (final unit in personKey(name).codeUnits) {
    sum = (sum * 31 + unit) % 1000003;
  }
  return sum % count;
}
