# Smoother motion and a livelier look

## Goal
Asked 2026-12-25: "smooth animation, graphical animation, eye catching UI".
Built in small slices with Flutter's own widgets only (no animation package),
each one switched off by the phone's "remove animations" setting and by Fun
mode off (`motionOff`), and each fine on every phone size.

## Behaviour
- **Tabs:** switching between Home, Transactions, Budget, Reports and More
  fades the new tab in and lifts it a little (0.22 s). Every tab stays built, so
  its scroll place and back stack are kept; a tab out of sight is not drawn,
  tapped or ticking. `TabFade` in `lib/core/widgets/tab_fade.dart`, used by
  the shell route in `app_router.dart`.
- **Top cards** (Home, Accounts, Budget, Reports, a month's entries): a faint
  white coin, a ring with a disc in it, sits behind the figures and grows in
  once (0.9 s); then it is a still, cached picture. No coloured dots: beside a
  chart they read as data. In the light theme the card has a soft teal shadow.
  `HeroCoins` in `lib/core/widgets/hero_coins.dart` and `heroDecoration` in
  `lib/core/theme/hero_gradient.dart`; the three cards that drew their own
  ground now share it.
- **Progress bars** (budgets, goals, loans, challenges, card limits, category
  shares and the rest, 17 places): the bar fills up to its value when the screen
  opens (0.7 s) and moves from the old to the new value when it changes. A bar
  reached by scrolling is already full, so scrolling never plays it. All use
  `GrowingBar` in `lib/core/widgets/growing_bar.dart`; the "working on it" bars
  of Backup and CSV import are left as they were.
- **Charts:** Home's spending line is drawn from the left with the gold dot
  running ahead to today, over a soft fill; in Reports the bars of the days rise
  in a wave, "Kept" counts up, and the months' chart eases to new figures
  (0.35 s; it used to move even with animations off). `AnimatedFraction` carries
  all of it, and counting amounts too, so none of them plays again on scrolling.
- **More page:** colored icon squares, and the groups arrive one by one; see
  `../settings/more-list.md`.
- **Cards feel pressed:** wallet cards, the one tap entries and Home's
  shortcuts sink to 96% under the finger and come back; a finger that starts to
  scroll lets go. `PressSink` in `lib/core/widgets/press_sink.dart`.
- App tests run with animations off (`testWithDatabase`); a test of motion calls
  `motionOn` as in `charts_motion_test.dart`.

## Tests
- `test/core/widgets/tab_fade_test.dart`
- `test/core/widgets/hero_coins_test.dart`
- `test/core/widgets/growing_bar_test.dart`
- `test/core/charts_motion_test.dart` (also every tab, moving, at 320 dp with
  text x2, 360 dp and 1024 dp)
- `test/core/widgets/motion_test.dart`
- `test/core/widgets/press_sink_test.dart`
