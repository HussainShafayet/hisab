# How long your money lasts

## Goal
Answer "taka koto din cholbe?" on Home: how many days the money in the accounts
lasts at the pace it was spent lately, which day it runs out, and whether it
reaches the next income. It needs no budget (Safe to spend today does).

## Behaviour
- A card under *Safe to spend today* (`money-lasts`), a Home section the
  person can put away (`HomeSection.moneyLasts`, `home-section-moneyLasts`).
- Enough entries: **About 23 days** (`lasts-days`, red when tight), *Runs out
  around 3 Nov* (`lasts-until`, with the year when it is not this year) and
  *Counted from ৳900.00 a day, your average of the last 10 days.*
  (`lasts-rate`). More than a year: *More than a year*, no day.
- With a running recurring income still to come: *Next income: Salary on 1 Nov
  (in 21 days).* (`lasts-income`) and either *The money lasts until then.*
  (green) or *The money runs out 11 days before it.* (red) (`lasts-verdict`).
- Messages in place of the days (`lasts-note`):
  - less than a week written down: *Write down your spending for about a
    week, and Taka Gelo Koi tells you how long your money lasts.*
  - no money in the accounts: *There is no money left in your accounts to
    count.* (red)
  - nothing spent in the days counted: *You did not spend anything in the
    last N days, so there is nothing to count from.*
- Nothing is shown before the first entry was a full day ago.

## Rules
- `moneyLastsOf` (`dashboard/domain/money_lasts.dart`), first match wins:
  1. `historyDays < 7` -> too early.
  2. `balance <= 0` -> no money.
  3. `spent <= 0` -> nothing spent.
  4. `perDay = ceil(spent / historyDays)`, `days = balance ~/ perDay`,
     `runsOutOn = today + days`; over 365 days -> more than a year, no day.
- `balance` is the Home total (accounts that count; a credit card's debt is
  already taken off it).
- `spent` and `historyDays` come from `DashboardRepository`: the full days
  before today, from the first income or expense written down but not further
  back than 30 days (`ReportsDao.firstEntryDate`). Today is left out, as it is
  not over. Transfers and balance adjustments are not spending, as everywhere.
- Next income (`nextIncomeOf`): the soonest rule that is an income, not paused,
  not past its end day, due after today. A day already due is left out (it is
  in *Due now* or was added by itself).
- Tight (`isTight`): with a next income, the money does not reach it
  (`shortBy > 0`); without one, fewer than 15 days.
- Recurring bills are not taken off again: the lately-spent average already
  holds them.

## Tests
- `test/features/dashboard/domain/money_lasts_test.dart`
- `test/features/dashboard/data/dashboard_repository_test.dart`
- `test/features/dashboard/presentation/money_lasts_card_test.dart`
