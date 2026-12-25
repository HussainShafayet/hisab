# The look of the app

## Goal
The app is known at a glance, and every page is built from the same few parts.

## Rules
- **Tokens** (`lib/core/theme/tokens.dart`): four corners (`Corners`: 4, 12, 20
  and 28 dp), four speeds (`Motion`: 150, 250, 700 and 1100 ms) and one scale of
  gaps (`gapScale`: 2, 4, 8, 12, 16, 20 and 24 dp).
- **Colors**: what follows the light or dark theme is in the `ColorScheme` and
  `FinanceColors`; every other fixed color is in `Palette`. By day the pages are
  khata paper, by night dark green ink; teal is the brand, the coin's gold the
  second color. Text keeps 4.5:1 on all of them.
- `test/core/theme/tokens_test.dart` fails when a corner, color, gap or duration
  is written by hand elsewhere. Drawings are free of this.
- **Letters**: see `bangla-font.md`.
- **The river** (`StreamRiver`), the app's own picture for "taka gelo koi": one
  stream splits into arms, each as wide as its real share. On Home's top card.
- A drawing under figures has no outlines (`ArtBackdrop.quiet`, all top cards): a
  line behind a figure reads as if it were struck out.
- **Category icons**: `CategoryMark` shows the app's own two-shade drawing for
  the common kinds (`categoryDrawings`), else the Material icon. The keys saved
  in the database are the same as before.
- **Vibration** (`Haptics`): a tab was picked, something was saved, something was
  removed that can be undone, something went wrong. A plain message has none.
- **Opening the app**: the logo on the color of the page, light or dark
  (`colors.xml`, `styles.xml`). On Android 12 and newer it takes the theme chosen in
  the app (`OpeningLook`), so a light app on a dark phone has no dark flash; older
  ones follow the phone.
- **Loading**: a page shows its shape (`PageSkeleton`) after a short moment; a
  small place such as a sheet shows a spinner.
- **An empty page** has a picture of its own (`EmptyPicture`: its icon in its
  color, with Takka asleep beside it while Fun mode is on), says what the page is
  for, and has a button for the first thing to do.
- **Card flights** (`CardFlight`): the card of an account, loan or goal flies to
  the page it opens, and back. Such a page starts from what the list knows, so the
  card is there in its first frame.
- With animations off (the phone's setting, or Fun mode off) nothing flies,
  flows or shimmers.

## Tests
- `test/core/theme/tokens_test.dart`, `test/core/theme/theme_contrast_test.dart`
- `test/core/widgets/design_widgets_test.dart`
- `test/core/widgets/card_flight_test.dart`, `card_flight_app_test.dart`
- `test/core/charts_motion_test.dart` (the river)
