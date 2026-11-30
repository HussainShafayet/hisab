# The tick when something is saved

## Goal
Asked 2026-11-30: saving should be felt and seen.

## Behaviour
A circle with a tick grows in the middle of the screen and fades (0.7 s), with
a light vibration; it takes no taps and stays while the screen that saved
closes. Shown after saving an entry (also *Save & new* and *Add several*), a one
tap entry, a balance audit and the wallets' starting amounts. With animations
off on the phone, only the vibration. `showSaveTick`.

## Tests
- `test/core/widgets/save_tick_test.dart`
