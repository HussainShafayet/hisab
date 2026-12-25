# Report as a PDF

## Goal
Hand the month to someone, or keep it on paper, without screenshots.

## Behaviour
- **Reports**, a PDF button at the top (feature `reportsExtras`, Standard and
  Full). It makes the report on the screen (month, year or custom range) into a
  PDF and opens the share sheet, in the language of the app.
- In it: the name of the app, the period, the day it was made; income, expense
  and what was kept; spending and income by category with shares; each account;
  the biggest expenses. More pages when one is full, each with its number.
- While income is hidden on the screen, income, what was kept, income by category
  and the income of the accounts are left out.

## Rules
- The pages are drawn by the app (`report_pdf.dart`) and each is put in the file
  as one picture (`core/files/image_pdf.dart`), about 180 dots an inch. The PDF
  packages for Dart do not join Bangla letters; this way they look as on the
  screen. The price: the text in the file cannot be selected.
- No package and no internet. The file is not saved by the app, only shared.
- The same numbers as the screen: transfers and balance corrections are not
  counted.

## Tests
- `test/core/files/image_pdf_test.dart`
- `test/features/reports/presentation/report_pdf_test.dart`
