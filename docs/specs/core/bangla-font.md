# The app's font

All text is drawn with **Anek Bangla** (Ek Type, from Google Fonts), bundled in
`assets/fonts/` in four weights (400, 500, 600, 700). Until 2026-12-25 only
Bangla had a font of its own (Noto Sans Bengali) and English used the phone's.

## Rules
- Bangla, English, both kinds of digits and the taka sign come from the same
  family (`appFont`, set in `AppTheme`), so a mixed line looks like one hand.
- Every phone shows the same letters. Nothing is downloaded while the app runs.
- What the font lacks (emoji, arrows) comes from the phone.
- Text painted by hand (Takka's coin) names the family itself.
- The files are fixed weights cut from the variable font at normal width, with
  only the Bangla, Latin and punctuation letters kept, about 235 KB each.
- The SIL Open Font License is listed under Open-source licenses.

## Tests
`test/core/theme/bangla_font_test.dart`
