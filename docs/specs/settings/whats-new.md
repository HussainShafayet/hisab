# What's new

The app itself says what an update changed.

## Behaviour
- After an update, Home shows **New in {version}** under the top card
  (`whats-new-card`). A tap opens the list; the cross puts it away. Either way
  it stays gone until the next version.
- **What's new** (Settings, About) lists the versions, newest first, in English
  or Bangla.
- A new install shows no card.

## Rules
- Setting `seen_version`, a device setting: not in a backup.
- `noteInstalledVersion` runs at start. With no value yet it saves the app's
  version when there are no entries, and an empty value when there are (an
  install from before this feature), so those people see the card.
- The notes are `releases()` in `whats_new/domain/releases.dart`. **Every
  version bump adds an entry at the top**; a test fails otherwise.

## Tests
`test/features/whats_new/whats_new_test.dart`.
