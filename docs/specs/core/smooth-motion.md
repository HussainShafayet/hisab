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

## Tests
- `test/core/widgets/tab_fade_test.dart`
