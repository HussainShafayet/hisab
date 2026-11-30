# Screen reader and wide screens

## Screen reader
Home's budget ring reads as one thing; a one tap entry says it writes the
expense today; the audit's difference and the save tick are announced.

## Wide screens (wider than 900 dp, a tablet held sideways)
- Home, Transactions, Budget, Reports and Accounts show two columns that scroll
  on their own, at most 1200 dp together (`WideColumns`). The left one has the
  top card (on Budget also the plan and carry over, on Home also Takka, the
  wallets, One tap and what can be spent today).
- These pages are a `WidePage` in the router. Every other page, the More tab
  included, keeps to an 840 dp column in the middle (`ReadablePageTransitions`
  wraps it in `ReadableWidth`).
- The lock covers the whole screen.
- A phone, and a tablet held upright, show one list as before.

## Not done
A walk through every screen with TalkBack on a phone; a list beside the entry
that is open.

## Tests
`test/core/widgets/readable_width_test.dart`, `wide_columns_test.dart`.
