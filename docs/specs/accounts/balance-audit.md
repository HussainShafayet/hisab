# Check the balance

## Goal
Asked 2026-11-30: the money in a wallet did not match, and finding why was a
nuisance.

## Behaviour
- Account page and the card menu on Accounts: **Check the balance**
  (`detail-audit`). It takes the place of *Adjust balance* (asked 2026-11-30:
  two buttons did the same). A credit card keeps *Adjust balance* and has no
  audit. Below the buttons, when checked before: *Checked 5 days ago, it
  matched.* (`audit-last`).
- The screen (`/more/accounts/<id>/audit`):
  - **What you have** (`audit-amount`; below zero allowed except for cash, a
    bank account can be overdrawn). A cash account can **Count the notes**
    (`audit-notes`: 1000 to 1; the total fills the amount).
  - **Result** (`audit-result`): written, counted, and *It matches*, *৳X is
    missing* or *৳X more than written*.
  - Matching: **Save this check** (`audit-save`).
  - Not matching: **Write the missing expense / income** (`audit-add`: the add
    form with account, type and amount), or **Adjust to ৳X** (`audit-adjust`:
    the usual correction, and the check saved, in one step).
  - **Check these first** (`auditClues`), each entry once: written twice (same
    day, type, amount, accounts), the same amount as the difference, that
    amount on another account (an expense when money is missing, income when
    there is more), dated after today. Corrections are not clues.
  - The entries since the day of the last check (30 days when never checked),
    also those typed in since with an older date; at most 50 listed.
  - **Earlier checks**.

## Data
No new table: `balance_audit_<account id>` in the app settings, a JSON list of
`{at, counted, expected, adjusted}`, newest 20. In poisha. It travels in a
backup with the other settings; damaged text reads as none.

## Last check on Accounts, and a weekly reminder (2026-11-30)
- Under an account's card on Accounts: *Checked 5 days ago, it matched.*
  (`card-checked-<id>`), once it was checked.
- Settings > Alerts and fun > **Weekly count reminder** (`count-reminder`, off,
  `count_reminder`): Fridays at 8 PM, six weeks ahead (`countRemindersFor`),
  leaving out a Friday within seven days of the latest check of any account.
  Its own channel (`audit`); a tap opens Accounts.

## Tests
- `test/features/accounts/domain/balance_audit_test.dart`
- `test/features/accounts/data/balance_audit_repository_test.dart`
- `test/features/accounts/presentation/balance_audit_ui_test.dart`
