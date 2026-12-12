# The name of the app

The app is called **Taka Gelo Koi** (English) and **টাকা গেল কই** (Bangla). It
was called Hishab / হিসাব before the first Play Store upload.

## Where the name shows

- **Under the icon**: `app_name` in `android/app/src/main/res/values/strings.xml`
  (Taka Gelo Koi) and `values-bn/strings.xml` (টাকা গেল কই).
- **Inside the app**: the English text says `Taka Gelo Koi`; the Bangla
  dictionary says `টাকা গেল কই`, with `-এর` (of) and `-তে` (in) after it
  (`টাকা গেল কই-এর ব্যাকআপ`, `টাকা গেল কই-তে আপনার {month}`). The key
  `tr('Taka Gelo Koi')` is the name on its own.
- **Play Store**: title `Taka Gelo Koi: Expense Tracker` (30/30) and
  `টাকা গেল কই: খরচের হিসাব` (24/30), see `docs/play-store/store-listing.md`.
  The short description keeps the word *hisab* so a search for it finds the app.
- Tagline: *Where did my money go?* / টাকা কোথায় গেল, জানতে চান?

## What was NOT renamed

These stay as they were, so old data, backups and installs keep working:

- The package and application id `com.hishab.app`, the Dart package `hishab`
  (`package:hishab/...`), and the class `HishabApp`.
- The database name `hishab`, the backup `_appId` (`hishab`), the method channel
  names (`hishab/auto_backup`, `hishab/app_lock`) and the `hishab://` link.
- The backup folder `Downloads/Hishab` and the file names `Hishab-backup.json`,
  `Hishab-auto-backup.json`, `hishab-backup-<date>.json` and
  `hishab-transactions-<date>.csv`.
- The user agent `Hishab/1.0`, and the badge *Hishab master* / *A week of
  hishab*, where *hishab* is the word for keeping accounts.
