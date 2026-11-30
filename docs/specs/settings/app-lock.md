# App lock

## Goal
The money records should not open for anyone who has the unlocked phone.

## Behaviour
- Settings > Privacy > **App lock** (`app-lock`, off at the start, saved as
  `app_lock`, travels in a backup). Switching it on or off asks for the phone's
  lock first. On a phone without a screen lock it cannot be switched on (*Set a
  screen lock on your phone first.*).
- The **phone's own** lock is used (fingerprint, face, PIN or pattern): there
  is no second PIN to forget.
- With it on, the app starts locked, and locks again after **one minute** or
  more away (`lockGrace`; a clock put back counts too). The lock screen asks at
  once; *Unlock* (`unlock`) asks again. What was open stays underneath, unseen
  and untouchable; back leaves the app.
- The window is `FLAG_SECURE`: blank in recent apps, no screenshots.
- A phone with no screen lock (removed later, or a backup restored on another
  phone) opens without asking: nobody is shut out of their own records.
- Reminder notifications are not hidden by it.

## How
- `android/app/src/main/kotlin/com/hishab/app/MainActivity.kt`, channel
  `hishab/app_lock`: `BiometricPrompt` with device credential from Android 11,
  the keyguard's confirm screen before. No library and no download.
- `lib/features/lock/`: gateway, rule, controller (`appLockedProvider`), gate
  (in `MaterialApp.builder`).

## Tests
- `test/features/lock/domain/app_lock_test.dart`
- `test/features/lock/presentation/app_lock_ui_test.dart`
- The Android side can only be tried on a phone.
