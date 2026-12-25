import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/transactions/domain/note_label.dart';

void main() {
  tearDown(() => setAppLanguage(AppLanguage.english));

  test('a note is as it was saved in English', () {
    expect(noteLabel('Lent to Rahim', ofLoan: true), 'Lent to Rahim');
  });

  test('the notes of the app are in Bangla', () {
    setAppLanguage(AppLanguage.bangla);
    for (final (note, shown) in [
      ('Lent to রহিম', 'রহিম-কে ধার দেওয়া'),
      ('Borrowed from রহিম', 'রহিম-এর কাছ থেকে ধার নেওয়া'),
      ('Received from রহিম', 'রহিম-এর কাছ থেকে পাওয়া'),
      ('Paid to রহিম', 'রহিম-কে শোধ'),
      ('Set off with রহিম', 'রহিম-এর সঙ্গে কাটাকাটি'),
      ('Late fee added by রহিম', 'রহিম-এর যোগ করা বিলম্ব ফি'),
    ]) {
      expect(noteLabel(note, ofLoan: true), shown);
      // Typed on an entry of one's own, the words stay.
      expect(noteLabel(note), note);
    }
    expect(noteLabel('Transfer fee'), 'ট্রান্সফার ফি');
    expect(noteLabel('Bazar: আলু, ডিম'), 'বাজার: আলু, ডিম');
    expect(
      noteLabel('লাঞ্চ (my part of ৳1,200.00)'),
      'লাঞ্চ (৳১,২০০.০০-এর মধ্যে আমার অংশ)',
    );
    expect(noteLabel('Late fee on loan from রহিম'), 'রহিম-এর ধারে বিলম্ব ফি');
    expect(noteLabel('Transfer to office'), 'Transfer to office');
  });
}
