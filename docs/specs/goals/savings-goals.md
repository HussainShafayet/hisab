# Savings goals

## Goal
Let someone save up for something (a laptop, a trip, Eid) in small steps and see
how far they have come. The money can be only recorded, or moved between
accounts as a transfer (see goal-categories-and-places.md); reports never count
it as spending.

## Behaviour
- **More > Savings goals** lists the goals, oldest first, under a summary of what
  is put aside across all of them. Empty, it invites the first goal.
- A goal card shows its icon in a ring that fills (`ProgressRing`), the name, `saved of target`, the
  percent, and one line on what to do next (`goalHint`):
  - reached: *Goal reached*;
  - no day: *X to go*;
  - day under 31 days away: *X to go by 12 Dec 2026*;
  - day further away: *Put aside X a month to reach it by 12 Dec 2026*;
  - day passed: *Past 12 Dec 2026 - X to go*, in red.
- **New / edit goal**: name (required, up to 60), target (above zero), an
  optional day to reach it by (cleared with the x), an icon out of 12.
- **Goal screen**: saved, target, percent, the hint, about how much a week, the
  days left, *Put money in* and *Take out* (a dialog: amount, note, day up to
  today), and the history of entries, newest first, each removable. The menu
  edits or deletes the goal.
- Deleting a goal asks nothing and removes its entries; accounts are not
  touched. *"name" deleted* stays 8 seconds with *Undo*, which puts the goal
  back with every entry (`deleteGoalWithUndo`, `restoreGoal`; the goal keeps
  its id unless that id is in use again, the entries get new ids).

## Rules
- `saved` = sum of the entries (above zero put in, below zero taken out);
  `left = max(0, target - saved)`; reached when `saved >= target`.
- Taking out more than `saved` is refused (*Only X is saved in this goal.*);
  so is removing an entry when money was taken out after it and would then
  exceed what is left. An entry is never zero.
- `perMonth = ceil(left / max(1, ceil(daysLeft / 30)))`, `perWeek` likewise with
  7. Both are null without a day, once reached, and from the day itself on.
- Days are dates (local midnight). `savings_goals.target > 0` and
  `goal_entries.amount <> 0` are checked in the database too.
- Schema version 8 adds `savings_goals` and `goal_entries` (entries go with their
  goal). Backup format 6 saves both; an older file reads as having none.

## Tests
- `test/features/goals/domain/goal_test.dart`
- `test/features/goals/data/goals_repository_test.dart` (rules, deleting,
  watching, backup)
- `test/features/goals/presentation/goals_screen_test.dart` (list, form, goal
  screen)
- `test/core/database/migration_test.dart` (version 7 to 8)

## The form leads the way (2026-12-25)

Like the entry form, one button at the bottom (`FormSaveBar`) names what is
missing and goes there, and becomes the save button once the form is ready, with
one sentence above it that says what saving does. Errors show in the same place.

At the top `GoalScene`: the goal's icon in the ring that will fill up (with what
is saved, when editing), its name and the target. Steps: *Say what it is for*,
*Write the target*. The sentence is the goal's own hint: with a day, how much to
put aside each month.

Putting money in or taking it out says what the goal holds after it (`ResultLine`, `lib/core/widgets/result_line.dart`):
"৳5,000.00 of ৳80,000.00 after this." or "Goal reached".
