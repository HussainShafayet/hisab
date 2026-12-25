# Photo of the receipt

## Goal
The paper of a fridge or a hospital fades and gets lost. Its photo stays with
the entry.

## Behaviour
- **Add / edit an entry > More details**: *Add a photo of the receipt* asks
  *Take a photo* or *Choose from your photos* (feature `receipts`, Standard and
  Full). The photo then shows small: a tap opens it over the whole screen (two
  fingers zoom, *Share* sends it), the cross takes it off. Nothing is saved
  until the entry is saved.
- The entry says *Receipt* in its list line. A copy of an entry has no photo.
- With the feature off, a photo that is there can still be seen and taken off.
- Leaving the form with a photo not saved asks first.

- Android may close the app while the camera or the photo picker is open. The
  form is kept for that time (`FormDraft`, device setting `entry_draft`, never in
  a backup). The next start opens it again, filled and with the photo
  (`retrieveLostData`), and says *What you were writing is back.* Leaving it
  asks. Once, and only within a day.

## Rules
- One photo for each entry, in the table `receipt_photos` (schema 27), keyed by
  the transaction. JPEG, at most 1200 x 1800 at quality 60: about 100 to 200 KB,
  small print still readable.
- The phone's own camera app and photo picker are used (`image_picker`), so the
  app asks for no camera or storage permission.
- Deleting an entry leaves its photo until the app next starts, so Undo brings
  both back; then photos without an entry are removed. They are never in a
  backup.
- Backup format 20 (`receiptPhotos`, base64). An older file has none.
- A split puts the photo on the first part.

## Tests
- `test/features/transactions/data/receipt_photo_test.dart`
- `test/features/transactions/presentation/receipt_ui_test.dart`
- `test/core/database/migration_test.dart`
