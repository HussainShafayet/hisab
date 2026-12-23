# What the wallets hold at the start

## Goal
Asked 2026-11-30, after a wallet that did not match: with every account starting
at zero, balances go below zero and never fit.

## Behaviour
- `/more/accounts/start`, opened from the first step of *Get started*.
- One amount field for each active account without entries (`opening-<id>`),
  filled with its opening balance when it has one. Credit cards are not listed.
  Below zero is allowed except for cash.
- **Save** (`opening-save`) sets the opening balance of the filled fields, all or
  none; an empty field changes nothing. *Wallets saved.*
- Accounts with entries are listed apart with a way to their **Check the balance**:
  moving the start of an account in use would hide what is wrong in it. With
  only such accounts the button says *Done*.

## Rules
`AccountsRepository.setOpeningBalances` refuses an account with entries (either
end) and a credit card. It sets the device setting `wallets_set`.

## Tests
- `test/features/accounts/data/opening_balances_test.dart`
- `test/features/accounts/presentation/opening_balances_ui_test.dart`
