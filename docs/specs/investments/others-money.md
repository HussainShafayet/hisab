# Someone else's money in an investment

Phone feedback (2026-12-01): part of the money in an investment is another
person's. It showed as the user's own, and handing it back had no place.

## Behaviour
- The investment page shows **Someone else's money**
  (`investment-add-others-in`) while the investment is open and has money not
  marked yet. It asks whose (`investment-person`), the amount, an account
  ("Only record it" unless the money is not in the accounts yet) and the day.
- While someone has money in it, a **Whose money** card (`investment-owners`)
  lists each person (`owner-<name>`) and **Yours, still in** (`owner-yours`),
  with **Gave their money back** (`investment-add-others-back`). That form
  chooses the person (when more than one), is filled with all of their money,
  and starts on the default account.
- A profit share is filled with the person's name when there is only one.
- The list, the tiles and Home show **your** money put in, still in and worth.
  The page's sums stay those of the whole investment.

## Rules
- Line kinds `othersIn` and `othersBack`; the note is the person's name,
  matched without spaces at the ends or capitals.
- No more can be marked than is still in and not marked; no more handed back
  than is that person's. A mark cannot be removed once more than the rest was
  handed back.
- With an account, the money moves as a **correction** (category
  "Investments"): never income or spending.
- Held = marked - handed back. Their part inside = the smaller of held and
  still in; the rest was taken out and waits.
  - your put in = put in - marked + (what left them beyond what was taken back)
  - your taken back = taken back - what left them (not below zero)
  - your still in = still in - their part inside
  - your worth = worth - their part inside
- So taking theirs out and handing it back leaves your figures as they were;
  handing it back from your own pocket makes that part yours.
- The return in taka is unchanged (their money counts at what they gave, so a
  gain or loss of the whole is yours). The percent, the facts card and the
  "most put in" order use your own money.
- Backup format 16. No database change.

## Tests
- `test/features/investments/data/others_money_test.dart`
- `test/features/investments/presentation/investments_ui_test.dart`
  (group "others' money")
