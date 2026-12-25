# Split an expense over categories

## Goal
One receipt from a superstore holds food, soap and a toy. Saved under one
category, the totals of all three are wrong.

## Behaviour
- **Add / edit an expense**: *Split over categories* under the category
  (feature `splitEntry`, Standard and Full). It opens a page with the amount at
  the top, a row for each part (category, amount) and what is left to give.
  *Put the ৳X left here* fills a part with the rest. *Done* needs two parts or
  more, each with a category and an amount, that add up to the amount. Without
  an amount on the form, the parts make it.
- Back on the form, the parts stand where the category was: a tap changes them,
  the cross goes back to one category. If the amount is changed after that,
  saving says so and saves nothing.
- Each part, on the page and back on the form, says how its category stands this
  month and what is left of the budget over it, with the parts as they are typed
  (`EntryStanding`). Two parts in one category or budget count together there.
- Saving makes one ordinary expense for each part, with the same account, date,
  note, trip and feeling, all or none. So budgets, reports, the CSV and the
  backup need nothing new. Each part is edited and deleted on its own.
- Editing an entry and splitting it: the entry becomes the first part, the
  others are added.

## Rules
- Dollars are shared in proportion to the taka, exact to the cent; a part that
  gets none has no dollars.
- Income, transfers and balance fixes are not split.
- Leaving the page or the form with parts not saved asks first.
- *Entered twice?* in Clean up compares the category too, so two equal parts are
  not called a mistake.

## Tests
- `test/features/transactions/domain/expense_split_test.dart`
- `test/features/transactions/data/save_split_test.dart`
- `test/features/transactions/presentation/split_expense_ui_test.dart`
