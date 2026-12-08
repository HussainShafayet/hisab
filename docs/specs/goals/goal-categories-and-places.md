# Goal categories, and where a goal's money is kept

Phone feedback (2026-12-08): goals should be grouped by kind, and putting
money into a goal should change the accounts, or the balances stop matching.
Money for a goal may sit in an account, or be taken out to somewhere else
(Wife's keeping, a Matir bank, a locker).

## Goal categories
- **Savings goals > Goal categories** (`goal-categories`, top bar) lists them by
  name, each with its icon and how many goals are in it. **New category**
  (`new-goal-category`) and a tap on a row open one dialog: a name (up to 40,
  not the same as another, any case), one-tap picks when new (Emergency fund,
  Hajj & Umrah, Wedding, Education, Home, Vehicle, Gadget, Travel, Health, the
  ones not made yet), and an icon out of the 12 goal icons.
- Delete (`delete-goal-category-<id>`) asks nothing. Its goals stay, without a
  category. *"name" deleted* stays 8 seconds with *Undo*, which brings the
  category back (with its id unless that id is in use) and puts the same
  goals back into it.
- The goal form has a **Category** row: None, each category, and **New
  category** (`goal-category-add`), which makes one and chooses it. A goal
  still on the plain icon takes the category's icon.
- The goals list is grouped under the category names (`goal-group-<id>`), in
  name order, with **No category** (`goal-group-none`) last. When no goal has a
  category the list looks as before.

## Where the money is kept
- Every place is an account (a Cash account named Wife's keeping, Matir bank,
  Locker...), so the total money and every balance stay right.
- **Put money in** has **From** (`goal-money-from-*`): *Only record it* or an
  account that is not a credit card. With an account, **Keep it in**
  (`goal-money-place-*`) picks another account, and saving makes a
  **transfer** From to Keep it in, with the goal's name (and the note) as its
  note. Not spending: reports do not count it.
- **Take money out** has **Take it from**: *Only record it* or an account that
  holds some of this goal, with how much (`{account} (has {amount})`). With an
  account, **Put it in** picks where it goes, and a transfer the other way is
  made.
- The first choices: a goal whose money was moved before starts on the place
  it was last put in, from the default account (or the first other one);
  a goal only recorded so far starts on *Only record it*. Taking out starts on
  the place holding the most.
- The goal page shows **Where it is** (`goal-where`): each account holding
  some of the goal and **Only recorded** for the rest. With nothing moved, a
  line says how moving works. Each moved entry in the history shows
  `From → To`.
- Removing a moved entry removes its transfer too (the dialog says so).
  Deleting a goal keeps the transfers: the money is still where it was put;
  Undo puts the entries back linked to the transfers still there.
- A transfer deleted from Transactions leaves its entry as only recorded.

## Rules
- Held in a place = moved in to it - moved out of it, by this goal's entries.
  Taking out of a place more than it holds for the goal is refused
  (*Only X of this goal is in that account.*). From and to must differ, and
  neither can be a credit card or an archived account.
- Schema 24: table `goal_categories`; `savings_goals.category_id` and
  `savings_goals.account_id` (the place last used), `goal_entries.transaction_id`,
  all set to null when what they point at is deleted. Backup format 17 saves
  the categories and the three links; an older file reads as having none.
