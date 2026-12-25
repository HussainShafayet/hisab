# Bangla UI

## Goal
Everything the app says can be read in Bangla, with Bengali digits, and the
language can be changed at any time.

## Behaviour
- Settings → Language switches between English and বাংলা. Every screen, dialog,
  message and button changes, and so do month and day names, and the standard
  Flutter texts (date pickers, OK, Cancel).
- Amounts, counts, percentages and dates are written with Bengali digits
  (`৳১,২৩৪.৫০`, `২৫%`). What is typed into the amount field stays 0-9.
- A clock time says the part of the day in front instead of AM/PM: *রাত ৮:১৫*,
  *দুপুর ৩:৪৫* (ভোর from 4, সকাল from 6, দুপুর from 12, বিকাল from 16, সন্ধ্যা
  from 18, রাত from 20). `formatClockTime` and `formatDayAndTime` write every
  clock time in the app.
- Names the person typed (accounts, people, notes, tags) are never translated.
  The accounts the app starts with are named in English.
- A category of the person's own with a common name (*Street Food*, *soft
  drinks*, *Bonus*) is shown in Bangla too, from
  `lib/core/l10n/bn_common_category_names.dart`. Upper and lower case and extra
  spaces do not matter, for these and for the app's own names.
- Any other category of the person's own can get a Bangla name on its form
  (see `categories/category-form.md`).
- The categories the app makes itself (the defaults, old and new, and the ones
  for loans, investments and corrections) are shown in Bangla: *Food* is
  *খাবার*. The saved name stays English, so rules, imports, the CSV and backups
  work the same in both languages. Search finds them by either name. Saving the
  edit form unchanged keeps the saved name; renaming makes it the person's own.
- Notes the app writes itself (*Lent to Rahim*, *Transfer fee*, *Bazar: ...*)
  are saved in English and shown in the language of the app, on old entries
  too. The words of a loan's note are only looked for on entries that move a
  loan's money, so the same words typed on another entry stay.
- The icons of categories are found by their Bangla names too, and icons and
  colors have names for a screen reader.
- Files are always the same whatever the language: backup, CSV (`Date,Type,...`
  and `yyyy-MM-dd`), and file names.

## How it works
- A text is written in English where it is used and passed through
  `tr('...')`; placeholders look like `{count}` and are filled from a map:
  `tr('{count} accounts included', {'count': 3})`. `plural(n, '1 account',
  '{n} accounts')` picks the form.
- `lib/core/l10n/bn_strings.dart` merges one map per feature (`bn_core.dart`,
  `bn_debts.dart`, ...), each mapping an English text to its Bangla. A text
  with no entry shows in English, so a missing translation never breaks a
  screen.
- The language is global state (`setAppLanguage`), set by `HishabApp` before it
  builds, and the whole tree is rebuilt when it changes (the app root's key is
  the language). That is why `tr` needs no `BuildContext` and works in enum
  labels and validation messages.
- `categoryLabel(name)` (`Category.label`, `TransactionItem.categoryLabel`,
  `categoryPathLabel`) looks a category name up in
  `lib/core/l10n/bn_category_names.dart`. Use it wherever a name is shown, and
  the plain `name` wherever one is compared, saved or exported.
- `noteLabel` (`TransactionItem.noteLabel`) does the same for the app's own
  notes; `iconName` and `colorName` for icons and colors.
- Numbers go through `localizeDigits` (`formatPoisha`, `formatPercent`, `tr`);
  dates use `intl` with the default locale, set together with the language.
  File names and CSV dates are formatted with the `en` locale.

## Rules
- Every `tr`/`plural` text must have a Bangla entry with the same
  placeholders (a test checks this against the source code).
- Technical details inside "The backup is damaged: {detail}" stay in English.

## Tests
- `test/core/l10n/translator_test.dart`
- `test/core/widgets/time_picking_test.dart` (clock times)
- `test/features/categories/domain/category_label_test.dart` and
  `test/features/categories/presentation/bangla_names_test.dart`
- `test/core/l10n/leftover_english_test.dart` opens the pages in Bangla, with
  Bangla data, and fails on any English left, also in what a screen reader
  says. A word that stays English (a brand, a file kind, a line to type) goes in
  its `_allowed`; anything else gets a `tr`. Dialogs and sheets are not opened.
- `test/features/transactions/domain/note_label_test.dart`
- `test/core/l10n/bn_strings_test.dart` (placeholders, coverage of the source)
- `test/features/settings/presentation/settings_screen_test.dart` (group
  "language")
- `test/features/transactions/presentation/small_screen_test.dart` (the main
  screens in Bangla at 360 dp, text x1.0 and x1.5)
