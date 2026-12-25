import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/debts/domain/person_face.dart';

void main() {
  test('a bank, a card and a shop are known by a word of the name', () {
    for (final (name, kind) in [
      ('Rahim', PersonKind.person),
      ('City Bank', PersonKind.bank),
      ('সিটি ব্যাংক', PersonKind.bank),
      ('City Bank card', PersonKind.card),
      ('Karim-er dokan', PersonKind.shop),
      ('রহিমের দোকান', PersonKind.shop),
      // Only whole words.
      ('Bankim', PersonKind.person),
      ('Ricardo', PersonKind.person),
      ('', PersonKind.person),
    ]) {
      expect(personKind(name), kind, reason: name);
    }
  });

  test('the letter is the first one, clear when small', () {
    expect(personLetter(' karim'), 'K');
    expect(personLetter('রহিম'), 'র');
    expect(personLetter('কৃষ্ণা'), 'ক');
    expect(personLetter('  '), '?');
  });

  test('one name has one color, however it is typed', () {
    expect(personColorIndex(' RAHIM', 8), personColorIndex('rahim', 8));
    final used = {
      for (final name in ['Rahim', 'Karim', 'Rabbi Bhai', 'মা', 'City Bank'])
        personColorIndex(name, 8),
    };
    expect(used.length, greaterThan(2));
    expect(used.every((i) => i >= 0 && i < 8), isTrue);
  });
}
