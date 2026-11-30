# Balance audit

## Goal
Asked 2026-11-30: the money in a wallet did not match, and finding why was a
nuisance.

## Behaviour
- Account page: **Balance audit** (`detail-audit`), not for a credit card or an
  archived account. Below the buttons, when checked before: *Checked 5 days
  ago, it matched.* (`audit-last`).
- The screen (`/more/accounts/<id>/audit`):
  - **What you have** (`audit-amount`). A cash account can **Count the notes**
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

## Not done
A weekly reminder to check; the date on the wallet cards of the Accounts screen.

## Tests
- `test/features/accounts/domain/balance_audit_test.dart`
- `test/features/accounts/data/balance_audit_repository_test.dart`
- `test/features/accounts/presentation/balance_audit_ui_test.dart`
