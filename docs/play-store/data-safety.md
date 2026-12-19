# Play Console: Data safety and other declarations

Suggested answers, from what the app really does (checked in the code on
19 December 2026: no analytics, ads or crash libraries; hosts are open.er-api.com,
api.gold-api.com, cdn.jsdelivr.net, and Google for Drive and for a linked
Google Form sheet (docs.google.com); all over HTTPS). They
are your answers to give: read each question in the form before you submit.

## Data safety
- Does your app collect or share any of the required user data types? **No.**
  Nothing from your records is sent to the developer or to a third party for the
  developer's use. The optional Google Drive backup goes to the user's own
  Drive: the user switches it on, and after that the app updates the file when
  it is left. The developer cannot see the file.
  - **This one is a judgment call.** Google's "collect" means any data sent off
    the phone, and its exception is written for a person uploading to their own
    drive when the app never collects or accesses that data. Read that part of
    the Data safety help page before you answer
    (https://support.google.com/googleplay/android-developer/answer/10787469).
  - The careful alternative: declare **Other financial info** and **Email
    address** as collected, not shared, optional, for app functionality,
    encrypted in transit.
- Is all of the user data collected by your app encrypted in transit? Not
  applicable (nothing is collected). The app's network calls use HTTPS.
- Do you provide a way for users to request that their data is deleted? Data is
  only on the phone: delete it in the app or uninstall. A Drive backup is deleted
  by the user in Drive.

## App content
- Privacy policy:
  https://github.com/HussainShafayet/hisab/blob/main/docs/play-store/privacy-policy.md
- Ads: **No ads.**
- App access: all features work without an account or a login. No access
  instructions needed.
- Content rating questionnaire: answer **No** to violence, sexual content,
  language, controlled substances and gambling; no user generated content and no
  sharing of location. Expected rating: Everyone.
- Target audience: 18 and over (not for children).
- News app: No. Government app: No. Health: No (it has no health features).
- Financial features: choose **My app doesn't provide any financial features**.
  The app only records the person's own money and loans between people; it does
  not hold money, make payments, lend, trade or offer insurance, crypto or
  advice. The form has no option for expense tracking or budgeting. Do not pick
  "Other" or "Financial advice": declaring a financial feature may bring the
  rule that such apps need an organization account.
- Advertising ID: the app does not use it (answer No).
- Permissions: only normal ones (internet, notifications, boot completed,
  vibrate, biometric for App lock). No SMS, call log, contacts, location,
  camera or microphone. The older fingerprint entry in the manifest comes from a
  library. No exact alarm permission.
