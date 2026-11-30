# Bangla font

Bangla letters, Bangla digits and the taka sign are drawn with **Noto Sans
Bengali** (Google Fonts), bundled in `assets/fonts/` in four weights (400, 500,
600, 700).

## Rules
- It is a fallback: Latin text keeps the phone's own font, and only what that
  font lacks comes from Noto Sans Bengali (`AppTheme`, `banglaFont`).
- Every phone shows the same Bangla, whatever its system font is. Nothing is
  downloaded while the app runs.
- Text painted by hand (Takka's coin) names the family itself.
- The SIL Open Font License is listed under Open-source licenses.

## Tests
`test/core/theme/bangla_font_test.dart`
