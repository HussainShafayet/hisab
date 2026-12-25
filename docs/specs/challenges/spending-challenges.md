# Spending challenges

## Goal
Make saving a game: "no rickshaw for a week", "food under ৳5,000 this month".
The person picks a dare, the app keeps score from the entries already being
written, and Home shows how it is going.

## Behaviour
- **More > Challenges** lists the challenges under *Running now*, *Coming up*
  and *Finished*. Each card has an icon for where it stands, its name, what it
  is about and its dates, a bar, and one line on its state. The menu has
  *Edit* and *Delete*. Delete asks nothing: *Challenge deleted* stays 8
  seconds with *Undo*, which puts it back with the same id (so a cheered win
  is not cheered again; `ChallengesRepository.restore`). With none, an empty state invites the
  first one. The **?** button opens the *Challenges* topic of the guide.
- **New challenge** (or *Edit*) is a form. A new one starts with **Quick
  start** buttons that fill it: *No-spend day*, *No-spend weekend* (the coming
  Friday and Saturday, or what is left of them), *No-spend week*, and *Rickshaw-free
  week* (only when there is a category called Rickshaw). `challengePresets`.
  The form:
  - *Spend nothing* or *Stay under a limit* (a limit adds *Spend at most*).
  - *What it is about*: *All spending* or an expense category; a category
    counts what is inside it too.
  - *How long*: 3, 7, 14 or 30 days, or *Starts on* and *Ends on* dates. The
    default is 7 days from today. Moving the start keeps the length.
  - *Start again when it ends*: when the challenge is over, the same one
    starts for as many days (`repeats`). It starts the day after it ended, or,
    if the app was not opened for longer, in the round that today is in. The
    old one stops repeating; the new one carries it on
    (`ChallengesRepository.renewRepeating`, run with the reminders each time
    the app opens or comes back). The card says *Repeats*.
  - *Name*: made from the choices (*No Rickshaw spending for 7 days*, *Spend
    under ৳5,000.00 in 30 days*), and kept as typed once the person writes
    their own.
- The status line says: *Starts tomorrow* / *Starts in N days*; *Day 3 of 7 ·
  5 days to go* (no-spend) or *৳500.00 left to spend · 3 days to go* (limit),
  *Last day*; *Completed: nothing spent!* / *Completed: you stayed within the
  limit.*; *Broken: ৳X spent* / *৳X over the limit*.
- **Home** shows a *Challenge* card for the running challenge that ends
  soonest (with *+N more* when there are others). It is not there when none is
  running.
- Wins earn badges: **Dare winner** (1), **Hat-trick** (3) and **Challenge
  champion** (10). A repeating challenge counts once for each round won.
- At the top of the list, a card (`challenge-wins`) counts the wins (*No
  challenge won yet* / *N challenges won*) and says what the next badge takes:
  *Win one for the Dare winner badge.*, *N more wins for the X badge.*, or
  *Every challenge badge is yours.* (`nextChallengeBadge`). A tap opens
  **Badges**. A broken challenge is not a win.
- A challenge that was **won** since the last visit gets confetti when the
  screen is opened (once; not when Fun mode is off, or for a win that ended
  more than a week ago).

## Rules
- A challenge is saved with: name (1 to 60 letters), kind, category (or none),
  limit (poisha; zero for no-spend), first and last day (both included, at
  midnight), whether it repeats, created time. Table `challenges`, schema 15
  (`repeats` added in 16).
- At most 366 days; the end cannot be before the start; a limit challenge
  needs a limit above zero; a category must exist, be an expense category and
  not be archived (a challenge keeps one that was archived later).
- What was spent is **never saved**: it is the expenses from the first
  midnight to the end of the last day, in the category and everything inside
  it at any depth (all expenses without a category). Transfers, income and
  balance adjustments are not spending (`ChallengesDao.watchWithSpent`).
- State (`ChallengeItem.stateOn(today)`): *broken* as soon as spending is above
  the limit (any spending for no-spend), even before the last day; otherwise
  *upcoming* before the first day, *won* after the last day, *active*
  between.
- The "cheered" mark of a win is kept in the app settings
  (`challenge_cheered_<id>`), so a win is cheered once (`takeNewWins`).
- It is in the backup (format 12, `challenges`; `repeats` from 13); an older
  file has none.
- Fun mode does not hide the cards; it only stops the confetti and the motion.

## Tests
- `test/features/challenges/domain/challenge_test.dart`
- `test/features/challenges/data/challenges_repository_test.dart`
- `test/features/challenges/data/challenges_backup_test.dart`
- `test/features/challenges/presentation/challenges_ui_test.dart`
- `test/core/database/migration_test.dart` (schema 15)

## Try one (2026-11-30)
With nothing running or coming (also on the empty screen), *Try one* lists the
ready challenges (`suggest-<preset>`); a tap opens the new form filled from it
(`/more/challenges/new?preset=…`). Rickshaw only with that category.

## Change (December 2026)
The Finished list shows the newest 5; with more, "Show all N finished" opens the rest and "Show fewer" folds them again. See core/ux-pass-phone-review.md.

## The form leads the way (2026-12-25)

Like the entry form, one button at the bottom (`FormSaveBar`) names what is
missing and goes there, and becomes the save button once the form is ready, with
one sentence above it that says what saving does. Errors show in the same place.

At the top `ChallengeDays`: the name, the dates and one empty circle for each day
up to a flag (after 31 days "+N"). Steps: *Write the limit* (only for a limit),
*Write the name*. The sentence is the promise: "Spend nothing on Food for 7
days."  With large text the two kinds are one above the other.
