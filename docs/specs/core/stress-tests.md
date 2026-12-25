# Stress tests

Two tests that try the app's money rules and its speed far beyond normal use.
They run small in the normal suite and grow with environment variables.
Everything is in memory: no phone, file or backup is touched, and nothing is
left behind.

## Random people

`test/stress/random_users_test.dart`. Each person does random things: entries,
transfers with fees, edits, deletes and undos, balance fixes, loans with
payments and charges, savings goals, archived accounts, and input that must be
refused. A separate simple book is kept beside the app.

- After every step: each account's balance and the total balance match.
- Every 50 steps and at the end: income, expense and the category sums of each
  month, what is left of each loan, and what is in each goal match.
- At the end: the backup restored into an empty app gives the same again.

```
STRESS_USERS=200 STRESS_STEPS=300 flutter test test/stress/random_users_test.dart
```

A failure names the person and prints the `STRESS_SEED` that plays exactly the
same steps again.

## Many entries

`test/stress/many_entries_test.dart`. One person with years of entries. It
checks the balance before and after a backup, and prints how long the reads
behind Home, the month's entries, the reports and the backup take. The times are
of this computer, so they have no limit in the test; a phone is slower.

```
STRESS_ENTRIES=50000 flutter test test/stress/many_entries_test.dart
```

## Not covered

Drawing the screens, taps, credit card dollars, budgets, recurring rules,
investments, and real phones.
