# Account page and the month on each card

Phone feedback (2026-11-05): "accounts route ta aro improve kora jay and UI also".

## Behaviour
- **A month line under every wallet card**: *In ৳50,000.00 · Out ৳1,250.00 · 3
  entries this month*, or *Nothing this month*. Balances hidden in Settings hide
  the amounts here too. (`ActivityLine`, `monthActivityProvider`.)
- **A share bar in the total card** (`share-bar`): one slice for each kind of
  account that holds something, as wide as its share (kinds with nothing or in
  debt are left out; hidden with the balances).
- **Tapping a card opens the account's page** (`/more/accounts/<id>/details`).
  Editing, adjusting and archiving stay in the card's menu, and the pencil on
  the page (`detail-edit`) edits.
  - The card (a credit card also shows its bill, limit and dollars).
  - **Add to this account**: *Expense*, *Income*, *Transfer* (`detail-expense`,
    `detail-income`, `detail-transfer`) open the add form already on this account
    and type (`/add?account=<id>&type=<name>`). Then one button to make the
    balance right: [Check the balance](balance-audit.md) (`detail-audit`), or for a
    credit card *Adjust balance* (`detail-adjust`).
    Not for an archived account.
  - A **month switcher** and a card with *In*, *Out* and *Net* of that month
    (`detail-summary`).
  - **Balance day by day** (`day-balances`, `DayBalanceCard`): a line through the
    balance at the end of each day of that month, up to today, with what it was
    at the start and what it became (*৳500.00 → ৳47,750.00*). Touching the line
    tells the day and its balance. Hidden balances leave the line only. Not shown
    for a month without entries.
  - Every entry that touched the account that month, by day, as in the
    Transactions tab; a tap opens it, a long press opens Edit / Duplicate /
    Delete (`showTransactionActions`; delete has an **Undo**). *Nothing on this
    account in {month}* when there is none.

## Rules
- `dayBalances` (`day_balances.dart`) works backwards from the balance now, taking
  off what came after, so the line always ends at the balance on the card.
  Balance fixes count here, as they move the balance.
- `activityByAccount` (`account_activity.dart`): income is in, spending is out; a
  transfer is out of the sender and in to the receiver (its fee is a separate
  expense on the sender); balance fixes are left out, as in every other total.
  `touching` picks the entries a given account sent, received or holds.
- The form takes `account` and `type` query parameters only when adding a new
  transaction that is not a card bill; an account that cannot be used (archived
  or gone) is ignored.

## Tests
`test/features/accounts/domain/account_activity_test.dart`, `day_balances_test.dart`,
`test/features/accounts/presentation/account_detail_test.dart`.
