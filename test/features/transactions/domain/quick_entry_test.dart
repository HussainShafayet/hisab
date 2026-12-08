import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/transactions/domain/add_transaction_options.dart';
import 'package:hishab/features/transactions/domain/quick_entry.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

Account account(int id, String name, {bool archived = false}) => Account(
  id: id,
  name: name,
  type: AccountType.cash,
  openingBalance: 0,
  includeInTotal: true,
  isArchived: archived,
);

Category category(
  int id,
  String name, {
  int? parent,
  CategoryType type = CategoryType.expense,
}) => Category(
  id: id,
  name: name,
  type: type,
  parentId: parent,
  icon: 'category',
  color: 0xFF9E9E9E,
  isArchived: false,
  sortOrder: id,
);

final options = AddTransactionOptions(
  accounts: [
    account(1, 'Cash'),
    account(2, 'bKash'),
    account(3, 'Old', archived: true),
  ],
  defaultAccountId: 1,
  expenseCategories: [
    category(10, 'Food'),
    category(11, 'Kacha bazar', parent: 10),
    category(12, 'Fish', parent: 11),
    category(13, 'Transport'),
    category(14, 'Bus & rickshaw', parent: 13),
  ],
  incomeCategories: [
    category(20, 'Salary', type: CategoryType.income),
    category(21, 'Business', type: CategoryType.income),
  ],
);

void main() {
  group('the amount', () {
    test('is the last number', () {
      expect(parseQuickEntry('rickshaw 50', options).amount, 5000);
      expect(parseQuickEntry('2 kg chal 300', options).amount, 30000);
    });

    test('understands k, hajar and lakh', () {
      expect(parseQuickEntry('rent 2k', options).amount, 200000);
      expect(parseQuickEntry('rent 1.5k', options).amount, 150000);
      expect(parseQuickEntry('rent 3 hajar', options).amount, 300000);
      expect(parseQuickEntry('car 2 lakh', options).amount, 20000000);
    });

    test('ignores commas, the taka sign and tk', () {
      expect(parseQuickEntry('bazar ৳1,250', options).amount, 125000);
      expect(parseQuickEntry('bazar 450 tk', options).amount, 45000);
      expect(parseQuickEntry('bazar 450টাকা', options).amount, 45000);
    });

    test('reads Bengali digits', () {
      expect(parseQuickEntry('রিকশা ৫০', options).amount, 5000);
    });

    test('is null when there is no number', () {
      expect(parseQuickEntry('rickshaw', options).amount, isNull);
    });
  });

  group('the type', () {
    test('is an expense unless the line says income', () {
      expect(
        parseQuickEntry('bazar 450', options).type,
        TransactionType.expense,
      );
      expect(
        parseQuickEntry('+bonus 5000', options).type,
        TransactionType.income,
      );
      expect(
        parseQuickEntry('salary 30k', options).type,
        TransactionType.income,
      );
    });

    test('leaves the plus sign out of the note', () {
      expect(parseQuickEntry('+ tuition 4000', options).note, 'Tuition');
    });
  });

  group('the account', () {
    test('is the one named in the line, case does not matter', () {
      final entry = parseQuickEntry('bazar 450 BKASH', options);
      expect(entry.account?.id, 2);
      expect(entry.note, 'Bazar');
    });

    test('is null when none is named, and archived ones are skipped', () {
      expect(parseQuickEntry('bazar 450', options).account, isNull);
      expect(parseQuickEntry('old 450', options).account, isNull);
    });
  });

  group('the category', () {
    test('is the one with that name', () {
      expect(parseQuickEntry('fish 300', options).category?.id, 12);
      expect(parseQuickEntry('transport 50', options).category?.id, 13);
    });

    test('is the one with the word in its name', () {
      expect(parseQuickEntry('rickshaw 50', options).category?.id, 14);
      expect(parseQuickEntry('bazar 450', options).category?.id, 11);
    });

    test('comes from everyday words', () {
      expect(parseQuickEntry('ilish 900', options).category?.id, 12);
    });

    test('follows the type', () {
      expect(parseQuickEntry('salary 30k', options).category?.id, 20);
    });

    test('is null when nothing fits', () {
      expect(parseQuickEntry('zzzz 10', options).category, isNull);
    });

    test('health with no person named is one\'s own', () {
      // Health has a group for each person, Myself first, as in the
      // defaults.
      final health = AddTransactionOptions(
        accounts: [account(1, 'Cash')],
        defaultAccountId: 1,
        expenseCategories: [
          category(30, 'Health'),
          category(31, 'Myself', parent: 30),
          category(32, 'Medicine', parent: 31),
          category(33, 'Doctor', parent: 31),
          category(34, 'Wife', parent: 30),
          category(35, 'Medicine', parent: 34),
          category(36, 'Doctor', parent: 34),
        ],
        incomeCategories: const [],
      );

      expect(parseQuickEntry('medicine 200', health).category?.id, 32);
      expect(parseQuickEntry('dawa 150', health).category?.id, 32);
      expect(parseQuickEntry('doctor 800', health).category?.id, 33);
    });
  });

  group('a person\'s word', () {
    // Health and Family & gifts have a group for each person, as in the
    // defaults.
    final people = AddTransactionOptions(
      accounts: [account(1, 'Cash')],
      defaultAccountId: 1,
      expenseCategories: [
        category(30, 'Health'),
        category(31, 'Myself', parent: 30),
        category(32, 'Medicine', parent: 31),
        category(33, 'Doctor', parent: 31),
        category(34, 'Wife', parent: 30),
        category(35, 'Medicine', parent: 34),
        category(36, 'Doctor', parent: 34),
        category(37, 'Parents', parent: 30),
        category(38, 'Medicine', parent: 37),
        category(39, 'Doctor', parent: 37),
        category(40, 'Children', parent: 30),
        category(41, 'Hospital', parent: 40),
        category(42, 'Hospital', parent: 31),
        category(50, 'Family & gifts'),
        category(51, 'Monthly support', parent: 50),
        category(52, 'Parents', parent: 51),
        category(53, 'Wife', parent: 50),
        category(54, 'Pocket money', parent: 53),
        category(55, 'Children', parent: 50),
        category(56, 'Baby food', parent: 55),
        category(60, 'Transport'),
        category(61, 'Rickshaw', parent: 60),
      ],
      incomeCategories: const [],
    );

    int? categoryOf(String line) => parseQuickEntry(line, people).category?.id;

    test('picks that person\'s own category', () {
      expect(categoryOf('bou oshudh 300'), 35);
      expect(categoryOf('wife medicine 300'), 35);
      expect(categoryOf('ammu doctor 800'), 39);
      expect(categoryOf('baccha hospital 5000'), 41);
      expect(categoryOf('বউ medicine 300'), 35);
    });

    test('works in Family & gifts too', () {
      expect(categoryOf('bou pocket money 1000'), 54);
    });

    test('with no person, or myself, it is one\'s own', () {
      expect(categoryOf('oshudh 300'), 32);
      expect(categoryOf('nijer hospital 2000'), 42);
    });

    test('leaves a category with no group for that person as it is', () {
      expect(categoryOf('bou rickshaw 50'), 61);
    });

    test('a whole category name comes first', () {
      expect(categoryOf('baby food 450'), 56);
      expect(categoryOf('parents 5000'), 37);
    });

    test('keeps the person in the note', () {
      expect(parseQuickEntry('bou oshudh 300', people).note, 'Bou oshudh');
    });
  });

  test('an empty or blank line says nothing', () {
    expect(parseQuickEntry('', options).isEmpty, isTrue);
    expect(parseQuickEntry('   ', options).isEmpty, isTrue);
  });

  group('the day', () {
    // Sunday 11 October 2026.
    final today = DateTime(2026, 10, 11, 14, 30);
    QuickEntry parse(String text) =>
        parseQuickEntry(text, options, today: today);

    test('yesterday, in English, Banglish and Bangla', () {
      for (final word in ['yesterday', 'gotokal', 'gatokal', 'গতকাল']) {
        expect(
          parse('rickshaw 50 $word').day,
          DateTime(2026, 10, 10),
          reason: word,
        );
      }
    });

    test('today, in English, Banglish and Bangla', () {
      for (final word in ['today', 'aj', 'aaj', 'ajke', 'আজ']) {
        expect(
          parse('rickshaw 50 $word').day,
          DateTime(2026, 10, 11),
          reason: word,
        );
      }
    });

    test('N days ago, in English and Banglish', () {
      expect(parse('bazar 450 2 din age').day, DateTime(2026, 10, 9));
      expect(parse('bazar 450 3 days ago').day, DateTime(2026, 10, 8));
      expect(parse('bazar 450 12 din age').day, DateTime(2026, 9, 29));
    });

    test('the number of days is not taken for the amount', () {
      final entry = parse('bazar 2 din age 450');

      expect(entry.amount, 45000);
      expect(entry.day, DateTime(2026, 10, 9));
    });

    test('the words of the day are not part of the note', () {
      final entry = parse('rickshaw ride 50 gotokal');

      expect(entry.note, 'Rickshaw ride');
      expect(entry.amount, 5000);
    });

    test('works with an account and an income', () {
      final entry = parse('+salary 30k bkash yesterday');

      expect(entry.type, TransactionType.income);
      expect(entry.amount, 3000000);
      expect(entry.account!.name, 'bKash');
      expect(entry.day, DateTime(2026, 10, 10));
    });

    test('a line with no day has none', () {
      expect(parse('rickshaw 50').day, isNull);
    });

    test('days are only read when today is given', () {
      final entry = parseQuickEntry('rickshaw 50 gotokal', options);

      expect(entry.day, isNull);
      expect(entry.note, 'Rickshaw gotokal');
    });

    test('a line of only a day is not empty', () {
      expect(parse('yesterday').isEmpty, isFalse);
      expect(parse('yesterday').day, DateTime(2026, 10, 10));
    });

    test('a number of days without the word for before is the amount', () {
      final entry = parse('tuition 2 days');

      expect(entry.amount, 200);
      expect(entry.day, isNull);
    });
  });
}
