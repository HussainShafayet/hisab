import 'package:hishab/core/l10n/translator.dart';

/// What one version brought, in the words of the person using the app.
class Release {
  const Release(this.version, this.news);

  final String version;
  final List<String> news;
}

/// The versions worth telling about, newest first. Every new version adds its
/// entry at the top (a test checks that the first one is the app's version).
List<Release> releases() => [
  Release('1.19.0', [
    tr(
      'A new look: colors of khata paper and dark ink, a font of its own for '
      'Bangla and English, and category icons drawn for the app, a rickshaw '
      'and a bowl of rice among them.',
    ),
    tr(
      'Where the money went, as a river on the top card of Home: the wider '
      'the arm, the more went there.',
    ),
    tr(
      'The balance of the account and the total of the category change while '
      'you type an amount, before you save.',
    ),
    tr(
      'More to see at a glance: today marked on your budgets, a bar under '
      'each day in Transactions, rings on loans, goals and festival funds, '
      'and the balance of an account day by day.',
    ),
    tr(
      'Forms that lead the way: the button at the bottom says what is still missing, a picture at the top takes shape as you type, and what will be saved is written in one sentence.',
    ),
    tr(
      "In Bangla, the app's own categories now have Bangla names, and you can give one to a category of your own. Times say the part of the day.",
    ),
    tr(
      'One expense over several categories, a photo of its receipt, and the '
      'report as a PDF to share.',
    ),
    tr(
      'Your total balance over time in Reports, and Clean up under More: '
      'mistakes to check, a balance check and doubled categories in one place.',
    ),
    tr(
      'Simple, Standard and Full: three modes for how much of the app you '
      'see. A new install starts in Simple. If you had the app before, nothing '
      'was put away: you keep Full. Pick yours under Settings, Modes.',
    ),
    tr(
      'How long your money lasts: a card on Home that tells how many days '
      'your money will last at the pace you spend.',
    ),
    tr(
      'Dollars on any account, and a dollar allowance for a debit or credit '
      'card: it shows how much of what your bank endorsed is left, and when '
      'it starts again.',
    ),
    tr(
      'Home asks once if you want a copy of your records in your own Google '
      'Drive.',
    ),
    tr(
      'The app is now called Taka Gelo Koi (টাকা গেল কই). Your records and '
      'backups work as before.',
    ),
  ]),
  Release('1.18.0', [
    tr(
      'Category icons: more than 200 icons with search, any emoji, or a photo from your phone.',
    ),
    tr(
      'Savings goals in groups of your own, and money put in a goal moves between your accounts, so balances stay right.',
    ),
    tr(
      'Archiving or deleting no longer asks first: Undo puts it back. Two new challenge badges.',
    ),
    tr('Health and Hospital by person, and a fuller Social category.'),
    tr(
      'Recurring: changing its date never adds a paid month again, it shows the next day before you save, and resuming skips the paused days.',
    ),
    tr(
      "A card's late fee or charge comes with its category chosen, or offers to make one.",
    ),
  ]),
  Release('1.17.1', [
    tr('A new day or month now shows by itself, without closing the app.'),
  ]),
  Release('1.17.0', [
    tr(
      'Someone else\'s money in an investment: mark whose it is, and hand it back without it counting as spending.',
    ),
    tr(
      'Recurring shows what is still waiting and the next day to come, and takes in a new day when you come back to the app.',
    ),
  ]),
  Release('1.16.0', [
    tr(
      'Paid someone their share of an investment profit? Write it on the '
      'investment: it is not spending, and not your income.',
    ),
  ]),
  Release('1.15.1', [
    tr('A new look for Accounts, Transactions, Budget and Reports.'),
    tr('A home screen widget to write an expense or income in one tap.'),
    tr('Get started asks what your wallets hold now.'),
    tr(
      'Each wallet shows when its money was last counted, with a weekly '
      'reminder if you want one.',
    ),
    tr('Hidden income can ask for your phone lock before it is shown.'),
    tr('Clearer Bangla letters, the same on every phone.'),
    tr('Two columns on a tablet held sideways.'),
    tr('A tick when something is saved, and smooth movement between screens.'),
    tr('After an update, Home tells you what is new.'),
  ]),
  Release('1.14.0', [
    tr('A new top card on Home, with one tap entries.'),
    tr('Hide balances and Hide income cover more places.'),
    tr('One Balance audit button where there were two.'),
  ]),
];
