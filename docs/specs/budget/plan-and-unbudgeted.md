# Plan, projection and spending with no budget

Phone feedback (2026-11-05): "budget route tao aro UI soho aro info diye improve
kora jay".

## Behaviour (Budget tab)
- **Projection** under the monthly budget (`overall-projection`): *At this pace
  you will spend ৳X, ৳Y over the budget* (red) or *..., within the budget*.
  `projectedSpend`: only the **everyday** spending goes on at the pace so far
  (divided by the days gone, carried to the end of the month). **Counted once**
  (`onceOnlySpend`): an expense with the category of a recurring expense and its
  amount or name (a bill), and any single expense of 10% of the budget or more
  (`oneOffSharePercent`). The recurring expenses still to come this month are
  added once (`upcomingBillsThisMonth`, the same figure Home uses). Nothing in
  the first two days of the month, before the month, or for a month that is
  over. Insights (*At this pace…*) uses the same figure.
- **Faster or slower** (`overall-pace`) compares the everyday spending with the
  room the budget leaves for it (the limit less what is counted once and the
  bills to come); no room left reads as faster.
  Why: rent paid on the 1st used to be multiplied by the days of the month.
- **Planned in categories** (`budget-plan`, shown when there is a monthly budget
  and at least one category budget): a bar and *৳A of ৳B is planned*, then
  *৳C is not planned yet* or, in red, *The categories ask for ৳C more than the
  month.* A category budget inside another one (Fish inside Food) is part of it
  and is not counted twice (`allocationOf`, `BudgetPlacement.countedInId`).
- **Spent with no budget** (`budget-unbudgeted`): the month's expenses in no
  budgeted category (nor inside one), as a total and the three biggest top-level
  categories, each with *Set budget* (`set-budget-<id>`) that opens *Add category
  budget* with that category chosen. Expenses with no category are listed as
  *No category* without a button. Transfers and balance fixes never count
  (`unbudgetedSpending`).

## Tests
`test/features/budget/domain/budget_insights_test.dart`,
`test/features/budget/presentation/budget_insights_ui_test.dart`.

## Today on the bars
The ring of the top card and the bar of each category budget carry a mark where
today stands in the month (`monthGone`: day 11 of 31 is 35%). A bar past its mark
is spent faster than the days go. Only in the month today is in, and only with
Budget extras (Standard and Full), like the pace chip. A line under *By category*
says what the mark is (`today-mark-note`), and screen readers hear *35% of the
month gone* after the share that is used. Tests: `budget_insights_ui_test.dart`.
