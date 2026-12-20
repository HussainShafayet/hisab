# Credit cards

## Goal
A credit card is money I owe the bank, not money I have. It is its own kind of
account (separate from a debit card) so it can show what is owed, what can
still be spent, and when the bill is due, and so paying the bill is one tap.

## Behaviour
- **Kind**: *Credit card* (and *Debit card*, the old "Card"). A credit card has
  two extra, optional, fields: a **credit limit** and a **bill due day** (1 to
  31 of every month; in a shorter month the last day).
- **Form**: the opening balance becomes **Already owed on this card**: type what
  is owed as a plain number. It is saved as a balance below zero. Switching the
  kind of a form flips the sign of what was typed, so the money keeps its
  meaning. Saving sets the reminders.
- **Wallet card**: the right side says **Owed** with what is owed (not a
  negative number); "In credit" when more was paid than owed. With a limit there
  is a bar and "৳1,500.00 left to spend" next to "Limit ৳2,000.00", or "Over the
  limit by ৳500.00" in amber.
- **Spending**: a card is a normal account in the transaction form. The preview
  says **Owed after this**, and warns only when the purchase goes over the limit
  (owing is normal for a card). Spending counts as an expense when it happens.
- **Paying the bill** is a transfer into the card, so it is not an expense. In
  Loans, on the "I'll give" tab, each card shows the bill day ("Bill due 15 Oct",
  "Bill due today", "Bill due tomorrow") and **Pay bill**, which opens the add
  form as a transfer to the card for what is owed. The money comes from the
  default account (or the first other one) and can be changed. A card that owes
  nothing says "Nothing owed" and has no button; a card without a bill day says
  "Set a bill day to get reminders". Tapping a card opens its account.
- **Reminders**: for the next two bill days of each open card with a bill day, a
  notification at 9 am the day before and on the day ("Credit card bill due
  tomorrow" / "… due today", "Pay your Visa bill on time to avoid charges."). No
  amount is in it, since it changes with every purchase.
- **Home**: the Loans card counts what is owed on cards in "I'll give" and points
  out a bill due within 5 days.

## Late fees and other charges (phone feedback)
"Liability-te je CC ache oita pore ar kisu add kora jay na": a bank adds a late
fee, an annual fee, interest or VAT that the person never spent, and there was
no place for it.
- **Add a late fee or charge** (`add-charge-<card>`) sits under every credit
  card: on Accounts, on the account page and in Loans (*I'll give*), also for a
  card that owes nothing. It opens a sheet, *What did the bank charge?*: Late
  payment fee, Annual fee, Interest, Over-limit fee, VAT or tax on charges, SMS
  or other bank charge, Another charge (`CardCharge`).
- The choice opens the add form as an **expense on that card** with the
  category (in *Fees & charges*: Late fee, Card annual fee, Card interest,
  Over-limit fee, Tax, Bank charge; *Another charge* takes *Fees & charges*
  itself) and the note filled in; the person types the amount. It adds to what
  is owed, counts as an expense, and the *Owed after this* preview and the
  over-limit warning work as for a purchase.
- The category is the active expense category by that name (the English name
  or its Bangla, `CategoriesRepository.findFeeCategoryId`). Nothing is made
  behind the person's back: when it is missing (deleted, or an install from
  before these were defaults), *Fees & charges* is filled in instead and the
  form shows *There is no "{name}" category yet.* with **Make it**
  (`category-suggestion`, `make-suggested-category`). Make it creates the
  category inside *Fees & charges* (`feeCategoryId`) and chooses it. The offer
  goes once another category is chosen. With no *Fees & charges* either, the
  category is left empty and the offer is the same (for *Another charge* it
  makes *Fees & charges*).
- Route: `AppRoutes.cardCharge(cardId, categoryId, note, suggestCategory)` =
  `/add?account=&type=expense&category=&prefillNote=&suggestCategory=`
  (form: `startCategoryId`, `suggestCategory`).

## When the limit is passed
Spending is never blocked (a bank often allows it and adds a fee). When the taka
or dollar limit is passed the card shows a box (`card-over-limit-<card>`): *৳500.00
is over the limit of this card.* and three ways on:
- **Pay the extra** (`pay-extra-<card>`): a transfer into the card for the part
  that is over (taka limit only).
- **Change the limit** (`raise-limit-<card>`): the account form, for when the
  bank raised the limit.
- **Add a late fee or charge** (above) for an over-limit fee.
Tests: `test/features/accounts/presentation/card_charge_ui_test.dart`.

## Dollars (dual currency cards)
A card such as EBL can show two limits, one in taka and one in dollars (for
example ৳111,200 and $74, after part of a ৳120,000 limit was moved to dollars).
The app keeps the balance in taka; dollars are written beside a taka amount,
never instead of it.
- **Card form**: *Credit limit* is the taka limit your bank shows (for a card
  with a dollar limit, the taka part only). *Limit in dollars* (optional) is the
  dollar limit. A short guide in the form says how to use the card.
- **Spending**: on a credit card account the add form shows a dollar field
  (*Spent in dollars* / *Refunded in dollars* / *Dollars this payment clears*).
  The amount field stays the taka the bank charged, so the card's balance is
  unchanged in kind. For an expense the form shows the rate it implies, and
  *Use today's rate* can fill the taka from the market rate.
- **Paying the bill** is a normal transfer from a taka account. *Pay bill*
  fills the dollars still due; change it to what this payment clears.
- **Under the card**, on the Accounts screen and in Loans ("I'll give"): the
  bill day, *Pay bill*, dollars spent this month, dollars still due, and what is
  left: `Left: X in taka and $Y in dollars`, and `About Z left in all` (the
  dollars at the latest rate, once there is one). On the wallet card itself a
  card with a dollar limit says `Limits X and $Y` instead of a bar.
- A transaction with dollars shows `$25.00` in its row.
- **Dollar tracking** (`card-dollar-tracking`) on the account page of a card
  with a dollar limit or any dollar entry (not a card with an allowance, which
  has its own box): one line, *$7.45 due · $66.55 left* (`dollars-summary`; past
  the limit *… over the limit*), and two buttons.
  - **Match with the bank** (`dollars-match`): type the dollar due the bank shows
    (`bank-due`; 0 is fine). That figure is the due from that moment: entries
    dated up to then are part of it, later spending is added and later refunds
    and payments are taken off. It does not change any entry or the taka
    balance, but the taka part of what is owed, and so the taka limit, follows
    the dollars due. The box then says the day it was matched
    (`dollars-matched`). Matching again replaces it; *Remove the match* goes
    back to counting from the entries. Only the latest match is kept. A card
    that gets a dollar allowance, or is no longer a credit card, forgets it.
  - **Details** (`dollars-details`), closed at first: the dollar limit, spent,
    refunded (only when something was), cleared by bills, still due and left,
    one line each, and a short line that says how still due is worked out. Under
    it *Entries with dollars*, newest first (six, then *Show all*): the day,
    what it was (*Spent*, *Refund*, *Bill payment*), the dollars, the taka beside
    them and the dollars still due after it. A match is a line of its own; the
    entries inside the bank's figure then show only their taka, without the old
    due or warning.
    Tapping an entry opens it to be changed. A refund or payment that cleared
    more dollars than were due then says so (*Cleared $17.55 more than was due.
    It counts for the spending after it.*): that is what makes the dollars due
    less than the dollars spent. The steps follow the same sum as the card
    (`cardDollarSteps`), so the last one ends where the card does.
- **Use today's rate** on a dollar expense fills an empty taka. After it, the
  taka follows the dollars as they are typed, until the taka is typed by hand.
  On a saved or copied entry it works the saved taka out again when the dollars
  were changed. The rate is only fetched when the button is tapped.
- On that page the lines under the card leave out *Dollars still due* and the
  dollars left, which the box says; the taka left is shown as *Left in taka*.
  The accounts list and Loans keep all the lines.
- Stored in `accounts.usd_matched_due` and `usd_matched_at` (schema 26, backup
  format 19).

## Rules
- Only a credit card keeps a limit and a bill day; another kind saves none. The
  limit is above zero; the bill day is 1 to 31.
- What is owed is the balance below zero: `owed = max(0, -balance)`;
  `available = limit - owed (+ credit)`. Archived cards and debit cards are not
  counted.
- The total balance counts a card like any account (what is owed lowers it),
  unless "Include in total balance" is off.
- Dollars: `due = max(0, spent - refunded - settled)` in US cents, where spent
  is dollar expenses on the card, refunded dollar income on it and settled the
  dollars of transfers into it. The two limits are separate pools:
  `usdLeft = usdLimit - due`; the dollars owed in taka are `due x rate`, where
  rate is taka per dollar on the latest dollar expense; with a dollar limit
  `takaOwed = owed - dollars owed in taka` (without one, dollars use the single
  limit and `takaOwed = owed`); `takaLeft = limit - takaOwed (+ credit)`;
  `totalLeft = takaLeft + usdLeft x rate`, known only with both limits and a
  rate. A limit is passed when `takaLeft < 0` or `usdLeft < 0`. The rate is the
  latest one, so the taka figures are close, not exact. Dollars are only
  accepted on a credit card (the card spent on, or paid into) and must be above
  zero; the dollar limit too.
- Schema version 7 adds `transactions.usd_amount` and `accounts.usd_limit`;
  backup format 5 saves both (older files read as none). CSV export gets a USD
  column.
- Schema version 6 adds `accounts.credit_limit` and `accounts.bill_due_day`;
  backup format 4 saves both (older files read as none). A spreadsheet import
  guesses *Credit card* from an account name with "credit" in it.

## Tests
- `test/features/accounts/domain/credit_card_test.dart`
- `test/features/accounts/data/credit_card_repository_test.dart` (saving,
  validation, spending and paying, backup)
- `test/features/accounts/presentation/credit_card_ui_test.dart` (the card, the
  form, spending)
- `test/features/accounts/domain/card_dollars_test.dart`
- `test/features/accounts/data/card_dollars_repository_test.dart` (saving,
  validation, the dollar totals, backup)
- `test/features/accounts/presentation/card_dollars_ui_test.dart` (the tile, the
  card on the accounts screen, the form)
- `test/features/debts/presentation/debts_screen_test.dart` (cards in Loans, Pay
  bill)
- `test/features/reminders/reminder_sync_test.dart`
- `test/core/database/migration_test.dart` (version 5 to 6, 6 to 7)
