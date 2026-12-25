# Loans (dhar / baki)

## Goal
Keep track of money lent to people (they will pay it back) and money borrowed
from people (I will pay it back), tick it off as it is paid, and see in one
place what is left between me and each person. Credit card bills show up here
too, on the "I'll give" side (see [credit cards](../accounts/credit-cards.md)).

The words are plain on purpose: "I'll get" and "I'll give", "I gave money" and
"I took money", "late", "All paid".

## Behaviour
More → **Loans** (বাংলা: ধার ও বাকি).

- **Top**: "I'll get" (money people owe me) and "I'll give" (money I owe, and
  what is owed on credit cards), plus "N loans are late" when any is late. When
  both people and cards are in "I'll give", a small line splits it.
- **Three tabs**:
  - *I'll get*: the loans where I lent, late ones first, then by due day, then
    the newest.
  - *I'll give*: the credit cards at the top (a wallet card with what is owed,
    what is left to spend, the bill day and a **Pay bill** button), then the
    loans where I borrowed.
  - *People*: one row per person with what is left between us ("Owes you",
    "You owe", "Even", "All paid"), how many loans, and "Late". A tap opens the
    person.
- **A loan card**: person, "Owes you" / "You owe", what is left, a ring around the badge for how much is paid (`ProgressRing`),
  "Paid ৳400.00 of ৳1,000.00" and when it is due ("Due 20 Oct", "Due today",
  "3 days late", "All paid"). "Show paid ones" brings the paid loans in (last).
- **Quick actions**: a long press opens a sheet (Add a payment, All paid, Send a
  reminder for money I will get, Edit, Delete). Swipe right to add a payment;
  swipe left to mark it All paid. **All paid asks first** (`PayAllDialog`):
  "This pays the {amount} that is left", and "Update my account too" with the
  wallet card (the loan's own account, or none; archived accounts are not
  offered). Confirming pays what is left, moves the chosen account (money in
  for a loan I gave, out for one I took) and says "All paid." with an
  **Undo**. Cancel changes nothing.
- **One person**: a card with who owes whom and the difference, the loans with
  that person (open first, then "Paid"), **Add loan** (name filled in), **Send a
  reminder** (when they owe me) and **Set off** (see below).
- The form leads the way, like the entry form (`FormSaveBar`,
  `lib/core/widgets/form_save_bar.dart`, shared by all forms): one button that
  names what is missing (*Write the name*, *Write the amount*, *Choose a
  category*) and goes there; once ready it is *Add loan*, with one sentence
  above it that says what saving does ("Rahim will owe you ৳500.00."). Errors
  show in the same place. At the top (`LoanScene`) me and the person, with the
  amount and an arrow between us that turns round with the kind of loan.
- **New loan**: two big choices, *I gave money* ("They will pay me back") or
  *I took money* ("I will pay it back"); the name (one-tap chips for names used
  before); the amount; **Update my account too** (a switch: when on, the account
  shows as a wallet card with its balance now and "After this", and can be
  changed); and **More details** (closed at first): the date, the pay back date
  and a note.
- **One loan**: what is left ("left to get back" / "left to pay back"), the
  progress, the day it was lent or borrowed, the due day, the note, **Add a
  payment** (amount filled with what is left, a day, a note, the account as a
  card), **All paid**, **Send a reminder** (money I will get), a link to
  everything with that person when there is more than one loan, the payments
  (newest first, each can be deleted), edit and delete.
- **Reminders**: a notification at 9 am the day before and on the day a loan is
  due ("Rahim should pay you ৳500.00." / "You should pay Karim ৳300.00."). A
  loan that is late already is not reminded again; the list and Home show it.
  Saving a loan with a pay back date asks to allow notifications.
- **Send a reminder** opens the phone's share sheet with a friendly message
  ("Hi Rahim, a quick reminder about the ৳500.00 you owe me, which was due on
  1 Oct. Please send it when you can. Thanks!"). It is the amount left, or for
  a person what is left between us.
- **Home** shows a Loans card (what I'll get and give, a red line for late loans
  and for a card bill within 5 days). It is left out when there is nothing.

- **The add button follows the tab.** *Add loan* (the button, and the one of an
  empty screen) starts a new loan the way of the tab that is open: on *I'll give*
  it starts as *I borrowed* (a liability), on *I'll get* and *People* as *I lent*.
  The form can still be switched. Route: `/more/debts/new?direction=borrowed`
  (`AppRoutes.newDebtGoing`). Test:
  `test/features/debts/presentation/loan_tab_direction_test.dart`.

- **Someone paid for me** (phone feedback, 2026-11-09): a friend pays a shop or
  a bill for me, so no money touches my accounts, but it is my expense and I
  owe it. On a new loan with *I took money*, the switch **They paid a bill for
  me** (`paid-for-me`) asks for an expense category (`paid-for-me-category`) and
  hides *Update my account too*. Saving makes the loan and the expense together,
  or neither (`PaidForMe`). The switch is not on the form when editing.
  - The expense counts in reports and budgets on the day of the loan. Its note
    is the loan's note, or "Paid by Rahim".
  - A transaction needs an account, so two entries go on the default account
    (or the first open one): the borrowed amount as a correction and the
    expense. They cancel, so the balance does not change. The form says which
    account.
  - After saving, the two are separate: deleting only the loan or only the
    expense leaves the other, and the balance moves by that amount. Changing
    the loan's amount later does not change the expense.

## Rules
- An amount is above zero. A due day is not before the day it was given. A name
  is required (at most 60 characters), a note at most 500.
- Two names are the same person when they match ignoring case and spaces
  ("Rahim" and " rahim ").
- A payment cannot be more than what is left. A loan is settled when nothing is
  left. Settled loans are not in the totals.
- **Everything can be edited** (name, kind, amount, day, due day, note, account),
  with two limits: the amount cannot go below what is paid, and the kind cannot
  change once something is paid (the payments went the other way). Payments
  keep their own balance changes.
- With an account, the balance moves through a transaction that is a
  *correction* (`is_adjustment`) in a **Loans** category: lending sends money
  out (expense type), borrowing brings it in (income type), a payment received
  brings it in, a payment made sends it out. Corrections are in the account
  balance but not in income, expense or budgets, so lending is not spending.
  The transaction list says "… · not in your totals".
- Editing a loan takes back the balance change it made and makes it again for
  the new values (the new account, amount, kind or day). A transaction the
  person deleted by hand stays deleted unless a different account is chosen. An
  archived account cannot be newly chosen; the one a loan uses already can stay.
- Deleting a payment or a loan also deletes the transactions it made, so the
  balances go back. Deleting such a transaction from the list does not stop the
  loan from being deleted.
- **Set off** (on a person who owes me and whom I owe): the same amount, the
  smaller of the two sides, is paid on the loans of both directions, earliest
  due first, with the note "Set off with Rahim". Only the difference is left. No
  account changes and no transactions. It asks first ("Then Rahim will owe you
  ৳700.00.") and says "Set off ৳300.00." with an **Undo**.
- The reminders of loans are set together with the recurring and card ones (see
  `reminder_sync.dart`); loan notification ids start at 100,000,000, card ones
  at 200,000,000. At most 60 loan reminders are kept.
- Backup format 4 holds loans (`debts`) and payments (`debtPayments`); older
  files still read. Restore replaces loans like the rest.

## Tests
- `test/features/debts/domain/debt_test.dart` (totals, people, set off,
  reminders)
- `test/features/debts/data/debts_repository_test.dart` (making, changing,
  setting off)
- `test/features/debts/data/debts_backup_test.dart`
- `test/features/debts/data/paid_for_me_test.dart`
- `test/features/debts/presentation/paid_for_me_ui_test.dart`
- `test/features/debts/presentation/debts_screen_test.dart` (tabs, quick
  actions, people, set off, cards, the form, one loan, changing a loan)
- `test/features/debts/presentation/loans_home_card_test.dart`
- `test/features/reminders/reminder_sync_test.dart`
- `test/core/database/migration_test.dart`
- `test/features/transactions/presentation/small_screen_test.dart` (the loan
  and card screens at 360 dp, text x1.0 and x1.5)

## Fewer taps (2026-11-22)
- **Add a payment** and **Add a late fee or charge** ask for what matters first:
  the amount, the account and (for a loan I took) the transfer charge or the
  expense switch. The date and the note are under **More details**
  (`payment-more`, `charge-more`); they start as today and empty.
- **Delete a payment** or a charge no longer asks: it goes at once with
  *Payment deleted.* / *Charge deleted.* and an **Undo** for 8 seconds. Undo
  puts back the very rows that were removed, with their ids, so an account
  archived since then is no obstacle and an entry edited by hand (category,
  note, trip) stays edited (`DebtsRepository.restorePayment` / `restoreCharge`,
  given what `deletePayment` / `deleteCharge` return). Undo of a payment is
  refused when what is left to pay no longer has room for it. A charge that the
  payments already cover cannot be deleted. A second deletion replaces the
  message, so only the latest one can be undone.
- **All paid** pays at once when there is no account that can be used (nothing
  to choose); otherwise it asks, as before.


## Change (December 2026)
Under a person's name the loan list says who owes whom, the day it was given and the note ("Owes you · 23 Dec · transportation"), so two loans of one person can be told apart. See core/ux-pass-phone-review.md.

- **What comes of it** (`ResultLine`, `lib/core/widgets/result_line.dart`): under the amount of *Add a payment*, what will be
  left ("৳600.00 will be left after this." / "This clears the loan."), with the
  chips *All of it* and *Half* (whole taka, rounded up). Under a late fee, what I
  will owe in all. A payment that is more
  than what is left says so at once, in red. The amount filled in is selected, so
  typing replaces it.

## Who a loan is with (2026-12-26)

`PersonAvatar` shows the person the same way everywhere: the loan list, the
People tab, the person's page, the loan's page, the loan form, Split a bill and
search.

- The first letter of the name (`personLetter`; a Bangla letter without its
  vowel sign) on a color picked from the name (`personColorIndex`), so one
  person always has one color. None of the colors is the green or red of the
  amounts.
- A name with the word bank, card, or shop / store / dokan / pharmacy (Bangla
  too) shows that icon instead (`personKind`). Only whole words count.
- In the loan list a small arrow in the corner says which way the money went;
  the ring around it still says how much is paid.
- No photos and no contacts permission. Nothing is saved for it.

Tests: `test/features/debts/domain/person_face_test.dart`,
`test/features/debts/presentation/person_avatar_test.dart`.
