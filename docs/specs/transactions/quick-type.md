# Quick type

## Goal
Add an everyday entry in one line (`rickshaw 50`, `bazar 450 bkash`,
`+salary 30k`) instead of walking through every field.

## Behaviour
- At the top of **Add transaction** (not when editing, not when paying a card
  bill) a button *One line* opens a line with a bolt icon: *One line: rickshaw
  50*. Beside it are **SMS** (see sms-paste.md) and *Add several*. Filling the
  form puts the line away.
- While typing, small pills show what was understood: income (only when it is
  one), the amount (or *No amount yet*), the category, the account.
- The tick (it appears once the line says something, so the hint has room; or the
  keyboard's Done) fills the form: type, amount, note,
  category, account. What was not understood stays as it was. A notice says
  *Filled in. Check it and save.* The entry is never saved without the Save
  button.

## Rules
- Pure parser: `parseQuickEntry` in `transactions/domain/quick_entry.dart`.
- **Amount** is the last number in the line. `2k`, `1.5k`, `3 hajar`,
  `2 lakh`, `450 tk`, `450 taka`, `৳1,250` and Bengali digits (`৫০`) all work.
- **Type**: an expense, an income when the line starts with `+` or has a word
  like salary, bonus, income, received, profit, refund, cashback, পেলাম.
- **Account**: a word of at least 3 letters equal to a word of an active
  account's name (English or Bangla), or at least 4 letters starting one. The
  word is left out of the note.
- **Category** (active, of the line's type), first hit wins: the whole text is
  a category name; a word is a category name; a word (4+ letters) is a word of
  a category name (shortest name wins: "rickshaw" -> "Bus & rickshaw"); the
  everyday words table of `suggestParent` ("ilish" -> Fish, the nearest
  existing parent when the exact one is gone).
- **A person's word** (after the whole-name check, so *Baby food* stays Baby
  food): bou / wife / stri / বউ, swami / husband, baccha / chele / meye / kids,
  ammu / abbu / baba / parents, nijer / amar / myself (`_personWords`). The
  other words are matched as above, then the category of that name inside the
  group named for the person, at any depth, is taken (`_ownOf`): "bou oshudh
  300" -> Health > Wife > Medicine, "ammu doctor 800" -> Health > Parents >
  Doctor, "bou pocket money" -> Family & gifts > Wife > Pocket money. When the
  person has no such category the match stays as it is ("bou rickshaw 50" ->
  Rickshaw). The person's word stays in the note. "Baby" is not a person's
  word.
- **Day** (needs today, which the add form gives): `today`, `aj`, `aaj`,
  `ajke`, `আজ`; `yesterday`, `gotokal`, `gatokal`, `গতকাল`; or a number, `din`
  or `days`, and `age` or `ago` (`2 din age`, `3 days ago`). The day is taken
  out before the amount, so the `2` of `2 din age` is not the amount, and it
  is not part of the note. The preview shows a pill with the day, and filling
  the form sets the *Today / Yesterday / date* choice. A number of days
  without the word for before (`tuition 2 days`) is just an amount.
- **Note** is what is left, first letter capitalised.
- Works offline, nothing is downloaded or sent.

## Tests
- `test/features/transactions/domain/quick_entry_test.dart`
- `test/features/transactions/presentation/quick_type_test.dart`
