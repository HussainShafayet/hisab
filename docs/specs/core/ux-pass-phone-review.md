# UX pass from a walk through the real phone (December 2026)

Every screen of the app was opened on the real phone (read-only, dark theme)
and the rows that got in the way or read badly were written down. This is the
first part: layout and wording. Bigger workflow changes wait for feedback from
the closed test.

## Goal
Nothing sits on top of an amount, a name is not cut when there is room, and the
words say what a button does. It has to hold on every phone: a small one
(320 dp wide), a big one, big letters, Bangla, a phone on its side and a tablet.

## Behaviour
- **The add button steps aside.** On the five main tabs and on every screen with
  its own add button (Accounts, Categories, Loans and a person's loans,
  Recurring, Bazar prices, Savings goals and their groups, Trips & events,
  Investments, Gold & silver, Challenges) the button hides while a list is
  scrolled down and comes back when it is scrolled up, at the top and at the
  end of the list (`ScrollAwareFabScope`, `ScrollAwareFab`). A sideways strip
  (the wallets, the filter chips) does not hide it. Switching main tab brings it
  back. A screen reader that scrolls through an action keeps the button.
  Every list already keeps 96 dp under its last row.
- **Home wallet cards** are 280 dp wide, or the screen less 32 dp on a smaller
  screen (`walletCardWidth`), so "Money Bag" and "Mobile banking" are whole
  beside the balance. At 250 dp they were cut to "Money ..." and "Mobile ban...".
- **The bell** is on Home only. It was on all five tabs and put the same red
  number on each screen. (See notifications/notification-history.md.)
- **Budget note on Home.** Over budget, it no longer reads "At the start of
  today -৳27,870.21 of the budget was left": it says *the budget was already
  ৳27,870.21 over, with 9 days to go* (and the bills still to come).
- **The privacy lines** (Backup & export, About, the guide) no longer say the
  app "never sends your data anywhere". They say the data stays on the phone
  and goes to the person's own Google Drive only when the Drive backup is on.
  (The Bazar list reads from a Google Form; it sends nothing.) This has to
  match the Data safety form in `docs/play-store/data-safety.md`.
- **Names.** *Light mode* is *Simple mode* (Light is the theme).
  *Balance audit* is *Check the balance* ("..., then adjusted" is "..., then
  corrected"). *Data check* is *Entries to check*. *New tag* is *New trip or
  event* (on Trips & events and in the add form). *Kept because you have data*
  is *Stays on because it has your data*. The group of goals with no goal group
  is *Other goals*, not *No category*.

- **Loan rows.** Under a person's name the row says who owes whom, the day the
  loan was given and the note: *Owes you · 23 Dec · transportation* (before: only
  *Owes you*, so two loans of one person looked the same). In a list of one
  person's loans the title (the day) and the note are as before.
- **Finished challenges.** The *Finished* list shows the newest 5; with more, a
  button *Show all N finished* opens the rest and *Show fewer* folds them again.
  The same challenge run again and missed made a long list of red rows.

## Rules
- Changing a name changes it everywhere: the screen, the guide (English and
  Bangla), the Bangla dictionary, the specs and the Play listing text. The old
  names in the "What's new" notes of earlier versions stay as they were.
- A new add button goes inside a `ScrollAwareFabScope` and is wrapped in
  `ScrollAwareFab`.

## Not done (needs a decision)
- Fewer cards on a fresh Home (it is three screens long): which cards go behind
  *Choose what Home shows*.
- A contact that is not a GitHub issues link (an e-mail or a form).
- ".00" on whole amounts (every amount and test in the app uses it) and visible
  labels for the icon-only buttons (they all have a tooltip for a screen
  reader).
- Month wrapped's title comes from the category with the most spending (Health
  is *The Careful One*), not from the budget. Left as it is.

## Tests
- `test/core/widgets/scroll_aware_fab_test.dart` (hide, show, ends, sideways,
  reset, four screen sizes)
- `test/features/dashboard/presentation/wallet_card_sizes_test.dart` (320, 360,
  427 and 800 wide, letters x1, x1.3 and x2, the real font; it fails at 250 dp)
- `test/features/dashboard/presentation/safe_to_spend_card_test.dart`
- `test/features/notifications/presentation/notifications_ui_test.dart` (the
  bell on Home only)
- `test/features/debts/presentation/debt_tile_subtitle_test.dart` (the loan row)
- `test/features/challenges/presentation/challenges_ui_test.dart` (the fold)
- the modes, backup, accounts, data check and tags tests, for the new names
