# Privacy policy and contact

## Goal
Google Play asks for a privacy policy on the web and in the app, with a way to
reach the developer.

## Behaviour
- Settings > About > **Privacy policy** (`privacy-policy`): the policy in the
  chosen language, with its date; *Write an email* writes to the developer.
- Settings > About > **Contact and feedback** (`feedback`): shows
  `supportEmail` and opens a new email to it in the phone's email app, with the
  app's name and version as the subject and nothing else filled in. A phone with
  no email app gets the address copied; the button beside it (`feedback-copy`)
  always copies. The address is the same on Google Play. The only web page the
  app opens is the rate service's, from its credit (see
  `../zakat/zakat.md`).
- The text is in `lib/features/settings/domain/privacy_policy.dart` and, the
  same in English, in `docs/play-store/privacy-policy.md` (a test compares
  them). **Change both** when the app starts sending or keeping something new,
  and the date.

## Tests
- `test/features/settings/presentation/privacy_policy_test.dart`
- `test/features/settings/presentation/support_email_test.dart`
