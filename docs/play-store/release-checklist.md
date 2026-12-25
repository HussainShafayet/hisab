# Release checklist for Google Play

## What is set up in the project (done)
- **Package** `com.hishab.app`, **minSdk 24**, **target and compile SDK 36**
  (Google Play needs a recent target; this is Flutter's default).
- **Version** from `pubspec.yaml` (`1.19.0+34`): the part after `+` is the
  versionCode. Every upload needs a higher number than the last one.
- **Upload key**: `~/hishab-release-key/upload-keystore.jks` (alias `upload`,
  RSA 2048, valid until 2056). Its passwords are in `android/key.properties`
  (not in git: `android/.gitignore` has `key.properties`, `*.jks`).
  SHA-1 `BB:7D:AE:CE:2D:BC:87:3F:4F:17:7C:58:F7:57:ED:0D:63:63:69:A7`,
  SHA-256 `DC:A1:58:03:0C:E5:8F:98:FB:63:BE:38:76:23:17:7E:40:46:F9:19:8D:06:03:7B:2D:34:A4:B9:C0:05:C4:88`.
  **Copy the `hishab-release-key` folder and `android/key.properties` somewhere
  safe** (a USB stick, a password manager). Anyone with them can upload as you;
  without them you cannot upload updates, though Play can reset an upload key
  (Console, App integrity, Request upload key reset).
- **Signing in `android/app/build.gradle.kts`**: a *bundle* build
  (`flutter build appbundle`) is signed with the upload key. An *APK* build keeps
  the debug key, so an APK for your phone still installs over the one already
  there.
- **Checked** on the 1.19.0+34 bundle (2026-12-12): all 64-bit native libraries
  are aligned to 16 KB or 64 KB (needed for Android 15+), no sensitive
  permissions (internet, notifications, boot completed, vibrate, biometric and
  the old fingerprint one, both from the App lock plugin), minSdk 24, target 36.
- **Texts, graphics, policy, declarations**: the other files in this folder.

## Before the first upload (state on 2026-12-19)
- [x] **Icon.** A question mark whose dot is a taka coin (2026-12-12). Made by
  `python3 -I tool/make_app_icon.py`: the Play icon, the launcher icons (old,
  adaptive and the monochrome layer for Android 13+ themed icons) and the logo
  files; then `python3 -I tool/make_feature_graphic.py` for the two feature
  graphics. Change the mark in the first script and run both again. The
  adaptive icon is drawn smaller (53% tall) so no round or squircle mask cuts it.
  Not on the phone yet: look at it on the phone (and with Themed icons on).
- [x] **Build a new bundle** (version 1.19.0+34, name Taka Gelo Koi, the new
  icon, the white notification icon, dollars on any account, the dollar
  allowance and the dollar tracking of a credit card, the developer and contact
  email in the privacy policy, a steady scroll on Home, the dollar box folded
  behind a button): built 2026-12-13 from `main` (merge commit `cef7090`),
  `build/app/outputs/bundle/release/app-release.aab` (70.8 MB), debug symbols in
  `build/symbols/1.19.0` (keep them: they belong to this bundle). The database
  is version 25. If anything in the app changes before the upload, build it
  again. The earlier bundles are gone (22 November, 1.10.1, still called
  Hishab; 12 December, without the dollar allowance; and the ones of 13
  December before the Home scroll fix and the dollar tracking).
- [x] **Checked the new bundle**: merged manifest (versionCode 34, versionName
  1.19.0, only normal permissions), 64-bit libraries 16 KB aligned, signed with
  the upload key (SHA-1 `BB:7D:AE:CE:...:63:69:A7`, as above), and the icons
  (the monochrome one and the notification one too) are inside.
- [x] **Build the bundle again**: built 2026-12-19 from `main` (merge commit
  `04aaae4`), with the rate service's credit and the clearer privacy policy.
  Still 1.19.0+34, signed with the upload key; debug symbols in
  `build/symbols/1.19.0`. The bundle of 13 December is replaced.
- [x] **Build the bundle again**: built 2026-12-20 from `main` (merge commit
  `30a8442`), with the smaller dollar tracking box, matching the dollar due with
  the bank, and the taka following the dollars after today's rate. Still
  1.19.0+34, signed with the upload key; debug symbols in
  `build/symbols/1.19.0`. The database is now version 26 and the backup format
  19. The bundle of 19 December is replaced.
- [x] **The new privacy policy is on `main`**, so the page Play links to says
  the same as the app.
- [ ] **Package name**: open
  https://play.google.com/store/apps/details?id=com.hishab.app and see that
  nobody else has it. It cannot be changed after the first upload.
- [ ] **Google Cloud** (before the testers install): consent screen name Taka
  Gelo Koi; publishing status **In production** (in "Testing" only listed test
  users get in, and their permission ends after 7 days).
- [x] **Screenshots** (8 for each language, 1080 x 2160, made-up data):
  `assets/screenshots/en` for the default listing, `assets/screenshots/bn` under
  the Bangla translation. The first four show Simple, as a new install is.
- [x] **Privacy policy URL** answers HTTP 200 today (the repository is public and
  the file is on `main`).
- [x] **Texts and graphics** match the new name: `store-listing.md` (with the
  modes in the description and the release notes), both feature graphics.
- [ ] **Keep the upload key safe**: copy `~/hishab-release-key` and
  `android/key.properties` somewhere else, before the first upload.

## Build the bundle
```
export PATH="$HOME/development/flutter/bin:$PATH" \
       ANDROID_HOME="$HOME/development/android-sdk" \
       JAVA_HOME="$HOME/development/jdk-21"
flutter build appbundle --release --split-debug-info=build/symbols/<version>
```
Output: `build/app/outputs/bundle/release/app-release.aab`. Keep the
`build/symbols/<version>` folder: it turns a crash stack trace back into names
(`flutter symbolize`). Do not use `--obfuscate` (enum names are stored in the
database).

## In Play Console (only you can do these)
1. Pay the one time registration fee and verify your identity. A personal account
   made after November 2023 must run a **closed test with at least 12 testers for
   14 days** before it can apply for production access.
2. **Create app**: name, default language, App, Free, accept the declarations.
3. **Set up your app** (Dashboard): privacy policy URL
   (https://github.com/HussainShafayet/hisab/blob/main/docs/play-store/privacy-policy.md,
   which works once the file is on `main` and the repository is public), app
   access, ads, content rating, target audience, data safety and financial
   features: answers in `data-safety.md`. The store listing also asks for a
   developer contact email, which Play shows to everyone.
   - **Trader status** (EEA and UK consumer law): a new account declares it at
     once. A free app without ads or purchases, made as a hobby, is usually
     not a trader; a trader's address and phone number are shown to the public.
     It is your own legal statement:
     https://support.google.com/googleplay/android-developer/answer/17594752
4. **Store listing**: `store-listing.md` and `assets/`; upload the phone
   screenshots in `assets/screenshots`.
5. **Release**: Testing, Closed testing (or Internal testing first), Create new
   release. Choose **Play App Signing** (the default): upload `app-release.aab`.
   Add release notes. Send to testers (add their Google emails to a list).
   At least 12 must stay opted in for 14 days in a row. Write down what they
   said and what you changed: the form for production access asks.
6. After the test period: Production, Create release, the same bundle or a newer
   one, countries (Bangladesh and others), and send for review.

## After the app exists in Play
- **App signing key**: Console, Test and release, App signing. Play re-signs the
  app with its own key, so an install from Play has a different signature from
  your sideloaded APK: **you cannot update one over the other**. Take
  Backup & export in Taka Gelo Koi, uninstall the APK, install from Play, restore.
- **Google sign-in for Drive**: the Android OAuth client in Google Cloud needs
  the SHA-1 of that **App signing key** (shown in the same page), or sign-in to
  Drive fails for people who installed from Play. The upload key's SHA-1 above is
  for the bundle only. (Noted as a reminder: nothing in the app needs to change.)
- **Android vitals**: from 15 February 2027 Play holds apps to limits on memory
  use; look at it after the testers have used the app. (The other new limit, on
  code size, starts at 10 MB of DEX; this app has about 1.5 MB.)
- Later updates: raise the version (`+N`), build the bundle, upload to a new
  release.

## Before each release
`flutter analyze`, `flutter test -j 2`, then the bundle.
