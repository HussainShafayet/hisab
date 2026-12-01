# A share of a profit that is someone else's

Phone feedback (2026-12-01): part of the money in an investment was another
person's. Its profit came in and had to be passed on, without losing the track
of the profit and without it looking like income or spending.

## Behaviour
- The investment page shows **Paid a profit share** (`investment-add-share`)
  while some profit line has something left to share.
- The form asks for the amount (all that is left, filled in), the account paid
  from (the profit's account, filled in), **To whom** and the day. With more
  than one profit to share, **From which profit** (`investment-share-source`)
  chooses; the newest comes first.
- Both lines stay in the list. The summary of the page and of the list shows
  **Share paid** next to **Profit received** (which stays the whole amount).
- Removing the share line makes that part yours again. A profit line with a
  share cannot be removed before its shares.

## Rules
- Line kind `profitShare`, above zero and at most what is left of its profit
  (`sourceEntryId`).
- The payment leaves the account as an **expense correction** (category
  "Investments"): not spending, not in budgets.
- The same amount of the profit's income becomes an **income correction**
  (`heldTransactionId`), dated and on the account as the income was, so income
  of the profit's month goes down and the balance stays. A partly shared income
  is split in two; a wholly shared one becomes the correction itself.
- A profit that was only recorded has no income to hold; the share can still
  move an account.
- **Your profit** = profit received - shares paid. It is used by the return,
  percent, facts card, profit by month (in the profit's month) and the sorting.
- Backup and restore carry the shares (format 15). Schema 22.

## Tests
- `test/features/investments/data/profit_share_test.dart`
- `test/features/investments/presentation/investments_ui_test.dart`
  (group "a profit share")
- `test/core/database/migration_test.dart` (schema 22)
