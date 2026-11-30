# The look of the main screens (design A)

Chosen from mockups 2026-11-30
(https://claude.ai/artifact/41CUNcqFx6iGkTt3SnjCDH), then matched to them
closely the same day.

- A teal top card (`HeroPanel`) on Home, Transactions, Budget, Reports and
  Accounts. Small figures on it sit in `HeroTile`s.
- The add buttons are gold (`floatingActionButtonTheme`).
- Rows and cards carry their icon on a rounded square.

## Accounts
- Total card: the total, what the month added, a bar of shares and each kind's
  amount in the color of its slice.
- **Your wallets** (with **Move money**, a new transfer, when two or more are
  active), then **Cards**.
- Every card is quiet (`AccountCard(plain: true)`). Only a balance below zero,
  or what a credit card owes, is named above the amount.
- Under a wallet's name: when it was last counted (green with a check when it
  matched), or, if never counted, what came and went this month. More than 14
  days after a count it says *Not counted for N days* with a **Count** button.
- A credit card carries its limit bar, due date and buttons inside the card.

## Budget
- Top card: ring, **Left to spend** (or *Over the budget by*), spent of limit,
  the pace as a chip, and two tiles: a day, and where the month may end.
- **By category** with **Add** (a button instead while there is none). Each
  budget is its own card: what is left on the right, bar, spent and percent.
- Then spending with no budget on an amber card, the plan, and carry over.

## Reports
- Top card: **Kept** (or *Overspent*), the share of income as a chip, Income and
  Expense tiles, a bar for each day (up to 62 days).
- Spending by category is a list, biggest first, each with a bar of its share
  (no pie). **See all** scrolls to the category tree.

## Transactions
- Top card: **In**, **Out**, **Kept** and the facts as chips.
- The rows of a day are one card (`GroupedRow`).
