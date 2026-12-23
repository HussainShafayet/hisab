# Dollars on any account, and the dollar allowance of a card

**Status:** built (schema version 25 here, 26 after the bank match; backup format
19), in the first Play release 1.19.0+34 (nothing was uploaded yet).
The owner answered the two open questions (a card may be a debit or a credit
card; the allowance starts again by the card's endorsement date) and agreed to
the spec as written. See *What was built* for where it differs.

## Goal
Two gaps, both found by the owner:
1. Something bought in dollars with a plain account (bKash, a bank account, a
   debit card) takes taka out of it, and there is no place to write the dollars.
   Today the dollar field exists only on a credit card.
2. A bank in Bangladesh *endorses* a card for dollars: a sum that may be spent
   in dollars, counted from the day it was endorsed. Every dollar spent uses it
   up. A person wants to see how much is left. Today only a credit card has a
   dollar limit, and it works as a second credit line that fills again when the
   bill is paid: right for a dual currency card, wrong for an endorsement, and
   a debit card has none at all.

The balance stays in taka, the taka the bank took. Dollars are written beside
a taka amount, never instead of it (as in `credit-cards.md`, *Dollars*).

## Behaviour
- **The dollar field on every account.** The add form shows *Spent in dollars
  (optional)* (and *Refunded in dollars* for an income) for any account, not
  only a credit card. The taka amount is what left the account; the dollars are
  kept with the entry and shown in its row (`$25.00`). *Use today's rate*, which
  a credit card has, fills the taka from the market rate for every account, and
  the form says the rate the two amounts imply. Nothing else changes for a plain
  account: no allowance, no dollar figures under it.
- **A dollar allowance on a card.** A *Debit card* or a *Credit card* can have
  one. In the account form, under the credit limit of a credit card or in its
  place for a debit card:
  - *Dollar allowance* (optional), in dollars: what the bank endorsed.
  - *Starts again* with four choices: **Every year**, **Every month**, **Never**
    (one total that only goes down, such as a single endorsement), and **When
    the bill is paid** (a credit card only; the behaviour of a dollar limit
    today, and the choice for a credit card that already has one).
  - *Endorsed on*, a date, for Every year and Every month: the day a period
    starts. A short line says what it means: *Resets every 1 March.*
  - *Already used in this period* (optional), in dollars, to match the bank
    when the card is added in the middle of a period.
- **The period.** Every year: from the endorsement date to the same date next
  year; Every month: from that day of the month to the same day next month (the
  last day of a shorter month). The period that holds today is the current one.
  A new period starts with nothing used.
- **What is used and left.** In the current period, `used` is the dollars of
  expenses on the card, less the dollars of refunds on it, plus *Already used*
  while it is the first period; never below zero. With *Never* the period is
  everything. `left = allowance - used`, and it can be negative.
- **Where it shows.**
  - The wallet card: `$275.00 left of $300.00` with a bar, in amber when more
    than 80% is used and red when over. A credit card with a taka limit shows
    both lines, as a card with two limits does today.
  - The account page: used, left, the period (`1 Mar 2026 to 28 Feb 2027`) and
    `Starts again in 41 days`.
  - The add form: for an expense on such a card, *Dollars left after this:
    $250.00*, and a warning, not a block, when it goes over: *Over the dollar
    allowance by $20.00*. The bank decides; the app records what happened.
- **Paying the bill** with dollars (*Dollars this payment clears*) exists only
  for a credit card that starts again *When the bill is paid*. For the other
  choices a payment into the card is a plain transfer.
- **Modes.** Dollars stay in Full, as now. They no longer need *Credit cards*
  (a debit card has them), so switching Dollars on does not switch on Credit
  cards.

## Rules
- Dollars are accepted on any account and must be above zero. A dollar
  *transfer* is accepted only into a credit card that starts again *When the
  bill is paid*.
- The allowance is above zero. *Already used* is zero or more. *Endorsed on* is
  needed for Every year and Every month, and may be a past date (it is how a
  card endorsed last year is entered). *When the bill is paid* is only for a
  credit card. A debit card, a credit card and no other kind saves an allowance.
- A credit card that has a dollar limit and none of the new fields is read as
  *When the bill is paid*: nothing changes for it.
- `used` and `left` are in US cents, like `usd_amount`. A refund after a reset
  lowers the used dollars of the period it falls in, never below zero.
- Schema version 25 adds `accounts.usd_reset` (text, null = as before),
  `accounts.usd_cycle_start` (date) and `accounts.usd_used_before` (cents).
  `usd_limit` is the allowance. Backup format 18 saves the three; older files
  read as none. The CSV export already has a USD column.

## What was built
- `dollar_allowance.dart` (the choices, the period, used and left),
  `DollarAllowanceBar` (on a wallet card), `DollarAllowanceDetails` (the account
  page), the fields in the account form, the dollar field and the *Dollars left
  after this* line in the add form, the dollar entries stream and
  `dollarAllowancesProvider`.
- The dollar field shows on every account **in Full mode** (Dollars is a Full
  feature); a debit card's allowance field in the account form needs Dollars on
  too (a card that has one keeps showing it). A credit card's *Limit in dollars*
  is shown as before.
- The wallet strip on Home does not show the allowance: its cards have a fixed
  height. Accounts, the account page and the add form do.
- The allowance does not show *Dollars still due* or the dollar limit of two
  limits: a credit card with an allowance is a taka card with one more line.
- Moving entries to another account (bulk edit) no longer refuses an entry with
  dollars.
- A card endorsed on a day later than today is refused by the date picker, not
  by the repository.
- The user guide has a *Dollars* section under Accounts (English and Bangla).

## Tests (planned)
- `dollar_period`: the period of a yearly and a monthly card, a 31st in a short
  month, an endorsement on 29 February, today before the first period, today on
  the first day of a period; used with refunds, never below zero; *Never*; the
  first period with *Already used*.
- The repository: dollars saved on a plain account and a debit card, refused
  when zero; a dollar transfer refused except into a *When the bill is paid*
  card; the allowance rules; an old credit card with a dollar limit still reads
  as *When the bill is paid* after the migration.
- Widget tests: the account form for a debit card and a credit card; the
  wallet card and the account page; the add form on a plain account (the field,
  the rate) and on a card with an allowance (the preview, the warning); Simple
  and Standard do not show the field; a backup round trip.
- The user guide (English and Bangla), and `bn_dollars.dart`.

## Out of scope
- A dollar account, whose balance is in dollars (Payoneer, cash dollars), with
  an exchange between it and a taka account. It changes every total, report and
  budget, so it is a milestone of its own, only if a person really holds dollars.
- A notification when most of the allowance is used, or when a period ends.
- Changing the allowance of a past period.

## Decisions for the owner
1. ~~Which accounts can have an allowance~~ Agreed: a debit card and a credit
   card. bKash, a bank account and cash do not.
2. ~~Over the allowance: warn or block~~ Agreed: warn.
3. A third reset choice, a fixed number of days from the endorsement (some banks
   endorse for 30 or 90 days). Not built: Every year, Every month and Never
   cover the cases heard so far. Open if a bank turns out to need it.
4. ~~The version~~ Decided: nothing was uploaded to Google Play yet, so the first
   release 1.19.0+34 carries all of it. No 1.20.0 for this.
