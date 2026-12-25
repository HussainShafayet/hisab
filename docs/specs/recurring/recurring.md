# Recurring transactions and reminders

## Goal
Rent, bills, a salary: things that come round again are entered once. The app
reminds you, or adds them for you.

## Behaviour
More → **Recurring** (বাংলা: নিয়মিত).

- **List**: one row per rule: its name, "Every month · Next 5 Nov", "Adds
  itself" / "Paused" / "Ended", and the amount (green for income, red for
  expense). Days not added or skipped yet show as "Waiting since 5 Oct" (or
  "2 waiting since 5 Sep"), followed by "Next" with the first day still to
  come: "Next" is never a past day (`nextDayAfter`). Tap to edit; the menu has Pause / Resume and Delete. Delete asks
  nothing: *"name" deleted* stays 8 seconds with *Undo*, which puts the rule
  back as it was (same id, next day and pause; `restoreRule`). The
  transactions it already made are kept.
- **New / edit**: Expense or Income, a name, an amount, a category (the picker),
  an account, how often (every week, month or year), *Starts on (the first date)* with the hint *It comes every
  week/month/year from this date.* (`start-hint`), an
  optional end day, and two switches:
  - *Add it by itself when it is due*: the transaction is added without
    asking.
  - *Remind me on the day*: a notification at 9 in the morning. For a rule
    that adds itself it says opening Taka Gelo Koi adds it (the adding happens only
    when the app runs). Turning it on asks to allow notifications; if they
    are refused a note says where to turn them on.
- **A first day already past** (a new rule, or the first day or how often
  changed): *Count the days already gone (n)* (`count-days-gone`), off by
  default. Off (*Left off, they are skipped.*), the rule starts on its first
  day on or after today (`countFrom`); on, those days are added (or wait).
  On an edit, n counts only the days after what was already added or skipped
  (`daysGone(from:)`).
- **Next one: {date}** (`next-due-preview`) under the first day shows the day
  the rule will wait for once saved (`nextDueOnSave`, the same function the
  repository saves with), so a changed day is seen before saving.
- **Pause / Resume**: resuming goes on from the first day on or after today
  (`setPaused(today:)`): the days that came while paused, and any left
  waiting, are left out, so an automatic rule never adds them all at once.
- **Due now**: a card at the top of Home (and of the Recurring screen) lists
  what is waiting: "House rent · Due on 5 Oct" with **Add** and **Skip**. A rule
  with several missed days shows the oldest and "and 2 more"; adding or
  skipping works through them one at a time, and **Skip all**
  (`skip-all-<id>`, shown when more than one is waiting) leaves them all out at
  once (`skipAllDue`: the rule moves to its first day after today). Add makes
  the transaction (dated that day, the rule's amount, the rule's name as its
  note); Skip leaves it out.
- What is waiting is worked out again when the app comes back to the front
  (`todayProvider`, see [new-day.md](../core/new-day.md)), so a new day shows without a restart.
- The app does the housekeeping at start, when it comes back to the front, and
  when a rule changes: it adds what is due for the rules that add themselves
  (catching up on missed days), then sets the reminders.

## Rules
- A rule is an income or an expense, never a transfer. The amount is above zero,
  the name at most 60 characters, the end day is not before the first day. The
  account and category must be active (one the rule already has may be archived
  later) and the category matches the type.
- Days (`nextOccurrence`): weekly is 7 days; monthly keeps the day of the month
  of the first day and uses the last day of a shorter month (31 Jan, 28 Feb,
  31 Mar); yearly keeps month and day (29 Feb becomes 28 Feb in other years).
- Catching up adds at most 60 days per rule per run. A rule whose transaction
  cannot be saved (the account was archived) stays waiting and shows in
  "Due now".
- Editing keeps the day the rule was waiting for, unless the first day or the
  frequency changed, which starts again from the new first day, but never on
  or before the last day already added or skipped, nor in that day's week,
  month or year by the old frequency (`restartDay`; weeks start on the
  Settings week start). Rent on the 5th, 5 Oct added: moved to the 1st it goes
  on from 1 Nov; moved to the 25th, from 25 Nov (October is not paid twice).
  Weekly: paid Monday, moved to Thursday, it goes on from next week's
  Thursday.
- Adding by itself does each rule in one database transaction that reads the
  rule again first (`addAutomatic`). The housekeeping can run twice at once
  (start and coming to the front, or the rules changing under it); a day is
  still added only once, and a run cut short leaves nothing half done.
- Reminders: for each active rule that asks (one that adds itself too), its
  next three days from today, and more within 70 days, up to nine (a weekly
  rule is reminded nine weeks ahead), at most 60 in all
  (`upcomingReminders`), each at 9:00. Ids are `rule * 10 + n`.
- Days in the list and in "Due now" show the year when it is not this year's
  (`dueDayText`).
  Past days are not reminded (they are in "Due now"). Scheduling uses inexact
  alarms, so no alarm permission is needed, and is redone after a restart of
  the phone. A scheduling failure never breaks the app.
- Reminder texts are in the language of the app when they are scheduled.
- Backup format version 3 holds the rules (`recurringRules`); older files have
  none and are read as having none.

## Android
`flutter_local_notifications` needs core library desugaring and, in the
manifest, the boot receiver and `RECEIVE_BOOT_COMPLETED`. Notifications use
the `POST_NOTIFICATIONS` permission the plugin declares.

## Tests
- `test/features/recurring/domain/recurring_test.dart` (dates, due days,
  reminders)
- `test/features/recurring/data/recurring_repository_test.dart`
- `test/features/recurring/data/recurring_backup_test.dart`
- `test/features/recurring/presentation/recurring_screen_test.dart`
- `test/core/notifications/reminder_scheduler_test.dart`
- `test/core/database/migration_test.dart` (version 4 to 5)

## The form leads the way (2026-12-25)

Like the entry form, one button at the bottom (`FormSaveBar`) names what is
missing and goes there, and becomes the save button once the form is ready, with
one sentence above it that says what saving does. Errors show in the same place.

At the top `RecurringScene`: the name, the amount (covered when income is hidden)
and the next three days as leaves of a calendar (fewer when it ends before), in
the color of an expense or an income. Steps: *Write the name*, *Write the
amount*, *Choose a category*, *Choose account* (the last two open the picker).
The sentence: "Every month ৳12,000.00 goes out of City Bank, next on 1 Jan.".
