# A new day while the app is open

Phone feedback (2026-12-01): on the first of a month the app still showed the
old one. What was worked out from the date was worked out once.

## Behaviour
- When the app comes back to the front, or just after midnight while it is
  open, what depends on the date is worked out again: Home, Accounts, the
  Transactions, Budget and Reports month, loans, goals, investments, recurring,
  insights, More's status and the notification bell.
- Transactions, Budget, Reports and an account's page move on to the new month
  (Reports also to the new year) only when they were on the current one. A month
  chosen by hand stays.
- A new entry (one or several) with nothing written takes the new day. Once
  something is written it keeps its date, and the day chips name it rightly.
- Dialogs keep the day they opened with.

## Rules
- `todayProvider` (midnight of today) is invalidated by the app on resume and
  by a timer just after midnight; it only notifies when the day differs.
- In a provider or a `build`, read the time with `ref.watchNow()`. Callbacks
  read `clockProvider`. A test refuses `ref.watch(clockProvider)`.

## Tests
`test/core/new_day_test.dart`
