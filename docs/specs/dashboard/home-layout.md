# A tidier Home

## Goal
Home has a lot on it. It should keep all of it and still read at a glance:
the money first, what needs doing next, the rest further down.

## Behaviour
- **The top card** (`total-balance`, design A chosen 2026-11-30): total balance
  with the eye (`toggle-balances`), *In* and *Out* of the month, the budget as a
  ring (`budget-ring`, opens Budget; *No monthly budget* without one) and a river
  of where the money went (`hero-river`, left out while nothing is spent): the
  three biggest categories and *Others*, each arm as wide as its share. The
  shares add up to exactly 100% (`percentShares`). A tap
  elsewhere opens Accounts. Each day's spending is in Reports. With *Hide balances*, balance, In and Out show dots and the river
  has no percentages;
  with *Hide income*, In shows the hidden-income dots and bar.
- **The wallets**: a tap opens the account's page with its entries; changing the
  account is the pencil there.
- **The order**, top to bottom: the top card; **Takka** (while Fun mode is on);
  the wallets; **One tap, written**; *You can spend today*; what needs the
  person (one bar for two or more, see below); welcome and *Month wrapped*; the
  shortcuts; **This month**: today and this week; plans and loans; top spending;
  recent; **Habits, tips and fun** (streak, regret, insights; closed until
  tapped).
- **One tap, written** (`quick-entry-<n>`, can be hidden in Customize Home):
  up to three expenses written three times or more in 60 days with the same
  amount, account, category and note (`quickEntriesOf`). A tap writes it today;
  *… written.* has an Undo for 8 seconds. A second tap on the same one within
  two seconds is ignored.
- Several warnings share a bar (`attention`): *N things need a look*, closed
  until tapped (it starts open if the one card in view was just used).
- The bar remembers its state (`home_more_open` in the app settings, off by
  default; it travels in a backup like the other settings).
- Before this, Takka, the streak, the backup card and the wrapped card were
  above the total balance, so the balance was nearly a screen down.
- Each card still hides by itself when it has nothing to say.
- (2026-11-29) The month and *You can spend today* moved above the warnings,
  which had pushed them off the first screen.

## Tests
- `test/features/dashboard/presentation/home_layout_test.dart`
- `test/features/settings/domain/app_preferences_test.dart`
