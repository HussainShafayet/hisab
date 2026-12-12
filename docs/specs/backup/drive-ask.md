# Ask once about the Google Drive backup

The copy in Downloads goes with a lost or reset phone, and the backup to Google
Drive is off to begin with (it needs a Google sign-in, so the person chooses).
Home asks about it **once**, at the moment there is something to lose.

## Behaviour
- After the **first entry**, while the backup to Google Drive is off and the
  question was never answered, Home shows a card: *Keep your records safe. A
  copy in your own Google Drive is still there if the phone is lost or reset.
  Turn it on?* with **Not now** and **Turn on**.
- The card sits in Home's bar of things that need a look (with a bill that is
  due, an account below zero, the two-week backup reminder), labelled *Back up
  to Drive*. Alone it shows as it is; with others it is inside the bar.
- **Turn on** does what the switch in Settings > Data does: Google's sign-in,
  then a first copy. When it works, the card is gone and never comes back. A
  sign-in that is closed leaves the card where it was, with the usual message,
  so the person can try again.
- **Not now** puts the question away for good. The switch stays in Settings >
  Data, and the two-week backup reminder is a separate thing.
- Never twice: a person who turned the backup on and off again is not asked.
- Not asked before the first entry, and not when the backup is already on.

## How it is kept
- `driveAskDue` in `backup/domain/drive_ask.dart` (entries, drive on, asked).
- `drive_asked` in the settings table, a device setting (`isDeviceSetting`):
  it is not in a backup and a restore does not bring the question back.
- `driveAskDueProvider` in `backup_providers.dart`, `DriveAskCard` in
  `backup/presentation/widgets/drive_ask_card.dart`, shown by
  `AttentionSection`.
- Bangla in `lib/core/l10n/bn_drive_ask.dart`; the user guide (Backup) says it
  in English and Bangla.

## Tests
`test/features/backup/domain/drive_ask_test.dart` and
`test/features/backup/presentation/drive_ask_ui_test.dart`. The test helper
`pumpAppWithDatabase` marks the question as asked unless a test sets
`drive_asked` to `false`, so other Home tests do not see the card.
