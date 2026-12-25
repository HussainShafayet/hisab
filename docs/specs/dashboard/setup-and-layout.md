# Setup checklist and choosing what Home shows

Phone feedback (2026-11-05): "existing ja ja ache oigulo ke aro user friendly kemne kora
jay". The user then said to do everything; these are the recommended items that
were not already there.

## Behaviour
- **Get started** (`setup-checklist`) on Home: *Get started: 2 of 5* with five
  steps, each one tap from where it is done: **say what your wallets hold**
  (see [opening balances](../accounts/opening-balances.md)), write the first
  entry, set this month's budget, make the first backup, turn on the Google
  Drive backup. A done step has a tick and no tap. The card leaves when all are
  done, or for good with its cross (`setup-dismiss`, device setting
  `setup_dismissed`). The wallets step counts as done when it was saved
  (`wallets_set`), any account has an opening balance, or there are 10 entries
  already (`establishedEntries`).
- **Choose what Home shows** (`home-customize`, the slider button in the app bar):
  a switch for quick buttons, safe to spend, how long your money lasts, plans and loans, top spending,
  recent, and the Takka/streak/insights section (`home-section-<name>`), saved as
  `home_hidden`. The total balance, what needs doing and this month's summary
  always stay.
- **Before the first entry** (2026-12-25, every mode) Home shows only the
  balance, Takka, the wallets, the welcome and *Get started*. What only sums up
  entries (`HomeSection.needsEntries`: top spending, recent; and today / this
  week) waits for the first entry instead of standing empty. Safe to spend waits
  too, unless there is a budget already.
- **Simple** has no *Top spending* on Home: Reports shows it. It is a switch
  under Modes for who wants it.

## Not done
A screen-by-screen audit of empty states, global search and a home-screen widget
from the list of ideas were not built.

## Tests
`test/features/dashboard/domain/home_layout_test.dart`,
`test/features/dashboard/presentation/setup_and_layout_test.dart`.
