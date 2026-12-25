# Total balance over time

## Goal
Tell at a glance whether the money grows or shrinks from month to month.

## Rules
- A card in Reports (`balance-history`), part of *More reports*, so from
  Standard on. It always shows the last six months up to now, whatever period
  the page is on.
- Each point is the total balance at the end of a month; the last one is the
  balance now, the same figure as on Home. The first is the month of the first
  entry. With fewer than two months the card is left out.
- It is counted back from today: the total now, less everything dated after the
  month. So it follows the accounts that count today; one put away or left out
  of the total since is not in it. Balance corrections and transfers to or from
  an account outside the total do change it.
- Above the line: how much it changed, green for more and red for less. When the
  line crosses zero, a dashed line marks it.
- *Hide balances* covers the change, and touching the line tells nothing.

## Tests
- `test/features/reports/data/balance_history_test.dart`
- `test/features/reports/presentation/balance_history_card_test.dart`
