# Add / edit transaction form

## Goal
Entering a transaction takes few taps and little room. The amount is a plain
number by default; the calculator is there when wanted.

## Behaviour
- Top: Expense / Income / Transfer.
- **Amount**: a large field typed on the system keyboard (numeric, decimal).
  New transactions start with the cursor in it. Next to it, a calculator button
  switches to the in-app keypad (`+ - × ÷`, backspace, hold to clear); the
  button then shows a keyboard icon to switch back.
- Leaving the calculator turns a sum into its result (`10+5` becomes `15`). If
  the sum cannot be worked out the calculator stays open with "Check the
  calculation first."
- While there is a sum, its result is shown under the field (`= ৳1,901.00`).
- The keyboard's "done" closes it and, for income and expense with no category
  yet, opens the category picker.
- **Category** (income / expense): one tile with the chosen category's path, or
  "Choose a category"; opens the [category picker](../categories/category-picker.md).
- **Account** (income / expense): a slim [wallet card](../accounts/wallet-cards.md)
  (`AccountCard(slim: true)`) **right under the amount**, so the keypad never
  covers it: the name, the balance and "After this"; tap to choose another. No
  credit limit line there. On a short window or with big letters (height under
  700 dp per text scale) the card is the compact one **below the categories**,
  which would be pushed behind the keypad otherwise.
- **Transfer**: "From" and "To" wallet cards, a swap button between them, a
  fee field, no category. With nothing chosen the cards ask "Where does the
  money come from?" and "Where does the money go?".
- **Pay bill** (from Loans): the form opens as a transfer into a credit card for
  what it owes. See [credit cards](../accounts/credit-cards.md).
- A [credit card](../accounts/credit-cards.md) account says "Owed after this"
  and warns only when a purchase goes over its limit.
- Date: Today / Yesterday / Pick date, and a time chip (`date-time`): *Now*
  until a time is picked (then saved at the picked time on the chosen day).
  Editing starts from the transaction's own time. List rows show the time
  under the amount (`tile-time-<id>`). Note: free text.
- **Save** saves and closes. **Save & new** saves, then empties the amount,
  category and note and puts the cursor back in the amount, keeping the type,
  account and date, so several things bought the same day can be entered one
  after another. A line says "Saved ৳250.00. Add the next one."
- Editing shows "Save changes" only. Duplicating opens an add form with the
  details copied, dated today.
- The category card is a twin of the account card: while an amount is typed both
  carry a pill with the change (`ChangePill`, *+৳250.00*) and a line *before →
  after* in the same size. Both pills hop at every change, so it is seen that two
  totals move. The bar and what is left of the budget are inside the card.
- On a small phone with big letters the category card has no pill, so the name
  keeps its room.

## The form says what comes next (2026-12-25)
The form most used has to be clear to someone who never saw it.
- **The button at the bottom names the next step** (`entry-next`,
  `nextEntryStep`): *Write the amount*, *Choose account*, *Choose where it goes*
  (transfer), *Choose a category*, and goes there. Only when nothing is missing
  do *Save & new* and *Save* (or *Save changes*) take its place, with the entry in
  one sentence above them (`entry-sentence`): *৳250.00 from Cash, for Food*.
- Errors stand right above that button, never scrolled away.
- **The money path** (`MoneyPath`) joins the account card and the category: an
  arrow down for an expense, up for an income, in the color of the amount once
  one is written, with *What was it for?* / *Where did it come from?* until a
  category is chosen, then *Spent on* / *Came from*.
- The amount has a ring while the keys type there.
- **Other ways to fill the form** are small named buttons at the top: *One line*
  (opens the [quick line](quick-type.md)), *SMS*, *Add several*.
- The quick grid always has something: the categories used often, then the first
  groups of the list, seven at most and *All*. The app's own categories for loans,
  investments and corrections are left out.
- *Split over categories* and the dollars stand side by side.

## Rules
- The amount field accepts digits (Bengali too) and one dot, two decimals, 12
  digits; commas and other characters are dropped (`sanitizeAmountText`).
- An amount that is empty, zero or negative is "Enter an amount."
- A category is required for income and expense, not allowed for a transfer.
- Nothing is cleared when saving fails.
- On a window shorter than 520 dp the whole form, keypad included, scrolls.
- A new category or account made from the form does not reset what was typed.

## Tests
- `test/features/transactions/presentation/transaction_form_screen_test.dart`
- `test/features/transactions/presentation/small_screen_test.dart`
- `test/features/transactions/presentation/transactions_screen_test.dart`
  (editing and duplicating)
- `test/features/transactions/domain/amount_calculator_test.dart`
  (`sanitizeAmountText`, `expressionHasOperator`)
- `test/features/transactions/presentation/amount_text_formatter_test.dart`

## Smaller and easier (keypad first)
Design: the canvas "Hishab add transaction redesign" (artboards 4 and 5).

- **Keypad first.** Typing the amount with the calculator keypad is the
  default (Settings > Type the amount with, still switchable to the keyboard,
  and the button beside the amount switches while typing). A new entry opens
  with the keypad on screen.
- **The keypad makes room.** Choosing a category (from the grid or the list),
  an account or the date puts the keypad away so the note, *More details* and
  Save are in view. A small *Edit* button beside the amount, or a tap on the
  amount, brings it back. Editing an existing entry starts with it away.
- **Quick categories.** While no category is chosen and some are used often
  (last three months, `frequentIdsFor`), a 4-column grid shows them with an
  *All* tile (`category-field`) that opens the full list; one tap chooses. Once
  a category is chosen, or when nothing was used yet, the single category tile
  is shown as before.
- (2026-11-29) The quick grid has no heading (Expense / Income above already
  says it) and its names may take two lines.
- **Slimmer account cards** (`AccountCard(compact: true)`): less padding, no
  account kind under the name; the balance and *After this* lines are the same.
- **More details.** The trip or event and the feeling are folded under a
  *More details* button (it opens by itself when the entry already has one of
  them). On a new transfer the same button holds the *Fee*; there is no button
  when editing a transfer (the fee is only for new ones). The dollars of a
  credit card stay out in the open, since they only appear when they matter.
- **Transfer.** From and To are two slim cards one above the other, each as
  wide as the screen (name and balance beside each other), with the swap
  button (`swap-accounts`) in a row of its own between them, on a thin line.
  (They were side by side before, with the button laid over the middle: it
  covered part of both cards and left each a small area to tap.) A card not
  chosen yet is a tile that says *From* or *To*.

Tests: `transaction_form_screen_test.dart` (groups *the amount*, *the keypad
and the quick categories*, *more details*), `feeling_ui_test.dart`,
`tags_ui_test.dart`, `settings_screen_test.dart` (calculator by default).
Test helpers: `typeAmount` presses keypad keys when the keypad is the entry
mode, `turnKeyboardOn`, `turnCalculatorOn`, `openMoreDetails`.

## Deleting from the list
- A row swiped to the left, past 60% of its width (a longer swipe than for
  editing), is deleted at once, with no question. A snack bar says
  *Transaction deleted* with **Undo**, which stays for 8 seconds
  (`undoDuration`, also for the other Undo bars: accounts, categories, loans,
  bazar). Undo puts the transaction back as it was.
- A swipe to the right, or a tap, opens the editor. A long press has Edit,
  Duplicate and Delete.
- **The editor has the same actions** (only when editing): a three-dot menu in
  the app bar with Duplicate (replaces the editor with a copy form) and Delete
  (closes the editor, *Transaction deleted* with **Undo**). The account page
  rows have the long-press sheet too. Both use `transaction_actions.dart`.

## How the category stands (phone feedback: "category-r current balance")
Under the category, once one is chosen, a line says what that category holds in
the month of the entry's date: *Spent on Food this month* with *৳4,200.00*
(`standing-now`), or *Received in Salary this month* for income. While an amount
is typed it follows live: *৳4,200.00 → ৳4,700.00* (`standing-after`).
- A bar (`standing-bar`, `ShiftBar`) shows what was there in full color and this
  entry in a lighter one. The whole is the budget; the entry's part turns red
  when it goes over. Without a budget the whole is the category with this entry
  in it, and the bar shows only while an amount is typed (`StandingLine.fill`).
- It sits right under the category, before *Split over categories*, so the keypad
  does not cover it. Screen readers get it as one sentence.
- The money counts the category and everything inside it, as the budget does:
  expenses (or income) only, never transfers or balance fixes
  (`ReportsDao.ownTotalsByCategory`, `categoryAndDescendantIds`).
- An expense also gets `standing-budget` when a budget covers the category:
  its own, or else the nearest one above it. *Budget for Food: ৳5,800.00
  left, ৳5,300.00 after this*; red *over by ৳1,200.00 after this* once the entry
  passes it. The left figure includes what was carried over (`BudgetItem.limit`).
- Editing an entry in the same category and month does not count it twice
  (`counted` in `standingLine`). Another month says *in Sep 2026*.
- Never blocks anything: it is a note, like the balance preview.
- Code: `domain/category_standing.dart`, `categoryStandingProvider`,
  `CategoryStandingNote`. Tests: `category_standing_test.dart` and
  `category_standing_ui_test.dart`.
